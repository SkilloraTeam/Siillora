import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/motion/motion.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/pressable.dart';
import 'chat_list_page.dart';
import 'chat_repository.dart' as repository;
import 'chat_store.dart' as legacy;

/// Halaman detail chat.
/// Mendukung chat lama (ChatStore) dan chat Supabase.
class ChatDetailPage extends StatefulWidget {
  const ChatDetailPage({
    super.key,
    this.conversation,
    this.chatConversation,
  }) : assert(
          conversation != null || chatConversation != null,
          'Salah satu jenis conversation harus diisi.',
        );

  final legacy.Conversation? conversation;
  final repository.ChatConversation? chatConversation;

  @override
  State<ChatDetailPage> createState() => _ChatDetailPageState();
}

class _ChatDetailPageState extends State<ChatDetailPage> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  final List<repository.ChatMessage> _messages = [];

  RealtimeChannel? _channel;

  bool _isLoading = false;
  bool _isSending = false;
  String? _error;

  bool get _isSupabaseChat => widget.chatConversation != null;

  bool get _canSend =>
      _input.text.trim().isNotEmpty && !_isSending;

  String get _chatName {
    if (_isSupabaseChat) {
      return widget.chatConversation!.partnerName;
    }
    return widget.conversation!.name;
  }

  String get _chatSubtitle {
    if (_isSupabaseChat) {
      return widget.chatConversation!.serviceName;
    }
    return widget.conversation!.status;
  }

  String get _initial => _chatName.isNotEmpty
      ? _chatName.substring(0, 1).toUpperCase()
      : '?';

  @override
  void initState() {
    super.initState();

    if (_isSupabaseChat) {
      _loadSupabaseMessages();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _toEnd(animate: false);
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();

    final channel = _channel;
    if (channel != null) {
      unawaited(
        repository.ChatRepository.instance.unsubscribe(channel),
      );
    }

    super.dispose();
  }

  Future<void> _loadSupabaseMessages() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final conversationId = widget.chatConversation!.id;

      // Pasang listener terlebih dahulu agar pesan baru tidak terlewat.
      _channel = repository.ChatRepository.instance.subscribeToMessages(
        conversationId: conversationId,
        onMessage: _handleRealtimeMessage,
      );

      final messages = await repository.ChatRepository.instance
          .fetchMessages(conversationId);

      if (!mounted) return;

      setState(() {
        for (final message in messages) {
          _addMessageIfNew(message);
        }
        _isLoading = false;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _toEnd(animate: false);
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _error = error.toString();
      });
    }
  }

  void _handleRealtimeMessage(repository.ChatMessage message) {
    if (!mounted) return;

    setState(() {
      _addMessageIfNew(message);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _toEnd();
    });
  }

  void _addMessageIfNew(repository.ChatMessage message) {
    final exists = _messages.any((item) => item.id == message.id);

    if (!exists) {
      _messages.add(message);
      _messages.sort(
        (a, b) => a.createdAt.compareTo(b.createdAt),
      );
    }
  }

  void _toEnd({bool animate = true}) {
    if (!_scroll.hasClients) return;

    final end = _scroll.position.maxScrollExtent;

    if (animate && !reduceMotion(context)) {
      _scroll.animateTo(
        end,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scroll.jumpTo(end);
    }
  }

  Future<void> _send() async {
    final text = _input.text.trim();

    if (text.isEmpty || _isSending) return;

    if (!_isSupabaseChat) {
      legacy.ChatStore.instance.send(
        widget.conversation!,
        text,
      );

      _input.clear();
      setState(() {});
      WidgetsBinding.instance.addPostFrameCallback((_) => _toEnd());
      return;
    }

    setState(() {
      _isSending = true;
    });

    try {
      await repository.ChatRepository.instance.sendMessage(
        conversationId: widget.chatConversation!.id,
        text: text,
      );

      if (!mounted) return;

      _input.clear();

      setState(() {
        _isSending = false;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) => _toEnd());
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isSending = false;
      });

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Gagal mengirim pesan: $error'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final legacyConversation = widget.conversation;

    final legacyMessages =
        legacyConversation?.messages ?? <legacy.ChatMessage>[];

    final messageCount = _isSupabaseChat
        ? _messages.length
        : legacyMessages.length;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: AppColors.fieldBorder.withValues(alpha: 0.35),
                  ),
                ),
              ),
              child: Row(
                children: [
                  const BackPill(),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _chatName,
                          style: AppText.sectionTitle.copyWith(fontSize: 16),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          _chatSubtitle,
                          style: AppText.subtitle,
                        ),
                      ],
                    ),
                  ),
                  ChatAvatar(initial: _initial, size: 36),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Gagal memuat percakapan.',
                                  style: AppText.label,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: AppText.subtitle,
                                ),
                                const SizedBox(height: 16),
                                TextButton(
                                  onPressed: _loadSupabaseMessages,
                                  child: const Text('Coba lagi'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: _scroll,
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                          itemCount: messageCount + 1,
                          itemBuilder: (context, i) {
                            if (i == 0) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: Center(
                                  child: Text(
                                    'Hari ini',
                                    style: AppText.subtitle.copyWith(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              );
                            }

                            final index = i - 1;

                            if (_isSupabaseChat) {
                              final message = _messages[index];

                              return _Bubble(
                                text: message.text,
                                mine: message.isMine(
                                  repository.ChatRepository
                                      .instance.currentUserId,
                                ),
                                animate: index >=
                                    _messages.length - 1,
                              );
                            }

                            final message = legacyMessages[index];

                            return _Bubble(
                              text: message.text,
                              mine: message.mine,
                              animate: false,
                            );
                          },
                        ),
            ),
            _Composer(
              controller: _input,
              canSend: _canSend,
              onChanged: () => setState(() {}),
              onSend: _send,
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.text,
    required this.mine,
    required this.animate,
  });

  final String text;
  final bool mine;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final maxW = MediaQuery.sizeOf(context).width * 0.74;

    Widget bubble = Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: maxW),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: mine ? AppColors.navyDeep : AppColors.card,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(mine ? 16 : 4),
            bottomRight: Radius.circular(mine ? 4 : 16),
          ),
          border: mine
              ? null
              : Border.all(
                  color: AppColors.fieldBorder.withValues(alpha: 0.5),
                ),
        ),
        child: Text(
          text,
          style: AppText.input.copyWith(
            fontSize: 13,
            height: 1.4,
            fontWeight: FontWeight.w400,
            color: mine ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );

    if (animate && !reduceMotion(context)) {
      bubble = TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        builder: (context, t, child) => Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(
              (mine ? 12 : -12) * (1 - t),
              8 * (1 - t),
            ),
            child: child,
          ),
        ),
        child: bubble,
      );
    }

    return bubble;
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.canSend,
    required this.onChanged,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool canSend;
  final VoidCallback onChanged;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(
            color: AppColors.fieldBorder.withValues(alpha: 0.35),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: AppColors.fieldBorder,
                  width: 1.1,
                ),
              ),
              child: Row(
                children: [
                  Pressable(
                    onTap: () => ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text('Lampiran chat belum tersedia.'),
                        ),
                      ),
                    scale: 0.9,
                    child: const SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(
                        Icons.add_rounded,
                        size: 22,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      onChanged: (_) => onChanged(),
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      style: AppText.input,
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        hintText: 'Tulis pesan...',
                        hintStyle: AppText.hint,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            enabled: canSend,
            label: 'Kirim pesan',
            child: Pressable(
              onTap: canSend ? onSend : null,
              scale: 0.92,
              child: AnimatedOpacity(
                opacity: canSend ? 1 : 0.4,
                duration: const Duration(milliseconds: 180),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: AppColors.navyDeep,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.send_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}