import 'package:flutter/material.dart';

import '../../core/motion/motion.dart';
import '../../core/motion/reveal.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/flow_scaffold.dart';
import '../../core/widgets/pressable.dart';
import 'chat_detail_page.dart';
import 'chat_repository.dart';

/// Layar 31: daftar chat dari Supabase.
class ChatListPage extends StatefulWidget {
  const ChatListPage({
    super.key,
    this.onBack,
    this.refreshTrigger,
  });

  final VoidCallback? onBack;
  final Listenable? refreshTrigger;

  @override
  State<ChatListPage> createState() => _ChatListPageState();
}

class _ChatListPageState extends State<ChatListPage> {
  final _query = TextEditingController();
  final _focus = FocusNode();

  late Future<List<ChatConversation>> _conversationsFuture;

  @override
  void initState() {
    super.initState();

    _conversationsFuture =
        ChatRepository.instance.fetchConversations();

    _focus.addListener(_onFocusChanged);
    widget.refreshTrigger?.addListener(_onRefreshRequested);
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  void _onRefreshRequested() {
    if (mounted) {
      _refresh();
    }
  }

  @override
  void didUpdateWidget(covariant ChatListPage oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.refreshTrigger != widget.refreshTrigger) {
      oldWidget.refreshTrigger?.removeListener(_onRefreshRequested);
      widget.refreshTrigger?.addListener(_onRefreshRequested);
    }
  }

  Future<void> _refresh() async {
    final future = ChatRepository.instance.fetchConversations();

    if (!mounted) return;

    setState(() {
      _conversationsFuture = future;
    });

    await future;
  }

  @override
  void dispose() {
    widget.refreshTrigger?.removeListener(_onRefreshRequested);
    _query.dispose();
    _focus.removeListener(_onFocusChanged);
    _focus.dispose();
    super.dispose();
  }

  String _formatTime(DateTime? dateTime) {
    if (dateTime == null) return '';

    final local = dateTime.toLocal();
    final now = DateTime.now();

    final isToday = local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;

    if (isToday) {
      final hour = local.hour.toString().padLeft(2, '0');
      final minute = local.minute.toString().padLeft(2, '0');
      return '$hour:$minute';
    }

    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');

    return '$day/$month';
  }

  @override
  Widget build(BuildContext context) {
    return FlowScaffold(
      title: 'Chat',
      subtitle: 'Percakapan kamu dengan penyedia jasa',
      onBack: widget.onBack,
      children: [
        Reveal(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _focus.hasFocus
                    ? AppColors.fieldFocus
                    : AppColors.fieldBorder,
                width: _focus.hasFocus ? 1.6 : 1.1,
              ),
            ),
            child: TextField(
              controller: _query,
              focusNode: _focus,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              style: AppText.input,
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                hintText: 'Cari percakapan...',
                hintStyle: AppText.hint,
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: AppColors.textHint,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        FutureBuilder<List<ChatConversation>>(
          future: _conversationsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.only(top: 50),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              );
            }

            if (snapshot.hasError) {
              return Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Center(
                  child: Column(
                    children: [
                      Text(
                        'Gagal memuat percakapan.',
                        style: AppText.subtitle,
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: _refresh,
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final q = _query.text.trim().toLowerCase();

            final items = (snapshot.data ?? [])
                .where((conversation) {
              return q.isEmpty ||
                  conversation.partnerName
                      .toLowerCase()
                      .contains(q) ||
                  conversation.serviceName
                      .toLowerCase()
                      .contains(q) ||
                  (conversation.lastMessage ?? '')
                      .toLowerCase()
                      .contains(q);
            }).toList();

            if (items.isEmpty) {
              return Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Center(
                  child: Text(
                    q.isEmpty
                        ? 'Belum ada percakapan.'
                        : 'Tidak ada percakapan untuk "${_query.text.trim()}".',
                    style: AppText.subtitle,
                  ),
                ),
              );
            }

            return Column(
              children: [
                for (var i = 0; i < items.length; i++)
                  Padding(
                    key: ValueKey(items[i].id),
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Reveal(
                      index: i + 1,
                      child: _ChatTile(
                        conversation: items[i],
                        time: _formatTime(
                          items[i].lastMessageAt ??
                              items[i].updatedAt,
                        ),
                        onTap: () async {
                          FocusScope.of(context).unfocus();

                          await Navigator.push(
                            context,
                            appRoute(
                              ChatDetailPage(
                                chatConversation: items[i],
                              ),
                            ),
                          );

                          if (mounted) {
                            _refresh();
                          }
                        },
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class ChatAvatar extends StatelessWidget {
  const ChatAvatar({
    super.key,
    required this.initial,
    this.size = 40,
  });

  final String initial;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.mist,
        shape: BoxShape.circle,
      ),
      child: Text(
        initial,
        style: AppText.label.copyWith(
          fontSize: size * 0.36,
          color: AppColors.navyDeep,
        ),
      ),
    );
  }
}

class _ChatTile extends StatelessWidget {
  const _ChatTile({
    required this.conversation,
    required this.time,
    required this.onTap,
  });

  final ChatConversation conversation;
  final String time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = conversation;

    final initial = c.partnerName.isNotEmpty
        ? c.partnerName.substring(0, 1).toUpperCase()
        : '?';

    return Pressable(
      onTap: onTap,
      scale: 0.98,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.fieldBorder.withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          children: [
            ChatAvatar(initial: initial),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          c.partnerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.label.copyWith(fontSize: 13),
                        ),
                      ),
                      Text(
                        time,
                        style: AppText.subtitle.copyWith(fontSize: 10.5),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    c.serviceName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.subtitle.copyWith(fontSize: 10.5),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    c.lastMessage ?? 'Mulai percakapan',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.subtitle.copyWith(fontSize: 11.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}