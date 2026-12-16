import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../chat/chat_repository.dart';
import '../../chat/chat_detail_page.dart';
import '../../order/order_progress_repository.dart';
import 'seller_order_repository.dart';

class SellerOrderDetailPage extends StatefulWidget {
  final String orderId;

  const SellerOrderDetailPage({
    super.key,
    required this.orderId,
  });

  @override
  State<SellerOrderDetailPage> createState() =>
      _SellerOrderDetailPageState();
}

class _SellerOrderDetailPageState
    extends State<SellerOrderDetailPage> {
  late Future<SellerIncomingOrder> _orderFuture;
  late final Stream<List<OrderProgressUpdate>> _progressStream;

  bool _processing = false;
  bool _openingChat = false;

  @override
  void initState() {
    super.initState();
    _loadOrder();

    _progressStream = OrderProgressRepository.instance
        .watchProgress(widget.orderId);
  }

  void _loadOrder() {
    _orderFuture = SellerOrderRepository.instance
        .fetchOrderDetail(widget.orderId);
  }

  void _refreshOrder() {
    setState(_loadOrder);
  }

  void _message(String text, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          backgroundColor: error ? Colors.red : null,
        ),
      );
  }

  String _formatRupiah(int value) {
    final text = value.toString();
    final result = StringBuffer();

    for (var i = 0; i < text.length; i++) {
      result.write(text[i]);
      final remaining = text.length - i - 1;

      if (remaining > 0 && remaining % 3 == 0) {
        result.write('.');
      }
    }

    return 'Rp$result';
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();

    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year}';
  }

  String _progressLabel(int progress) {
    if (progress == 0) return 'Belum dimulai';
    if (progress < 25) return 'Persiapan';
    if (progress < 50) return 'Tahap awal pengerjaan';
    if (progress < 75) return 'Pengerjaan';
    if (progress < 100) return 'Penyelesaian';
    return 'Siap dikirim untuk pemeriksaan';
  }

  Future<void> _openChat(SellerIncomingOrder order) async {
    if (_openingChat) return;

    setState(() => _openingChat = true);

    try {
      final conversationId = await ChatRepository.instance
          .getOrCreateConversation(order.id);

      final conversations =
          await ChatRepository.instance.fetchConversations();

      ChatConversation? conversation;

      for (final item in conversations) {
        if (item.id == conversationId) {
          conversation = item;
          break;
        }
      }

      if (conversation == null) {
        throw Exception('Data percakapan tidak ditemukan.');
      }

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatDetailPage(
            chatConversation: conversation!,
          ),
        ),
      );
    } catch (error) {
      _message('Gagal membuka chat: $error', error: true);
    } finally {
      if (mounted) {
        setState(() => _openingChat = false);
      }
    }
  }

  Future<void> _updateStatus(
    SellerIncomingOrder order,
    String status,
  ) async {
    final isAccepting = status == 'accepted';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          isAccepting ? 'Terima Pesanan?' : 'Tolak Pesanan?',
        ),
        content: Text(
          isAccepting
              ? 'Apakah Anda yakin ingin menerima pesanan ini?'
              : 'Apakah Anda yakin ingin menolak pesanan ini?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(isAccepting ? 'Terima' : 'Tolak'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _processing = true);

    try {
      await SellerOrderRepository.instance.updateOrderStatus(
        orderId: order.id,
        newStatus: status,
      );

      if (!mounted) return;

      _message(
        isAccepting
            ? 'Pesanan berhasil diterima.'
            : 'Pesanan berhasil ditolak.',
      );

      Navigator.pop(context, true);
    } catch (error) {
      _message('Gagal memperbarui pesanan: $error', error: true);
    } finally {
      if (mounted) {
        setState(() => _processing = false);
      }
    }
  }

  Future<void> _startOrder(SellerIncomingOrder order) async {
    if (_processing) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Mulai Pekerjaan?'),
        content: const Text(
          'Apakah Anda yakin ingin memulai pekerjaan ini?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Mulai'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _processing = true);

    try {
      await SellerOrderRepository.instance.startOrder(
        orderId: order.id,
      );

      if (!mounted) return;

      _refreshOrder();
      _message('Pekerjaan berhasil dimulai.');
    } catch (error) {
      _message('Pekerjaan belum dapat dimulai: $error', error: true);
    } finally {
      if (mounted) {
        setState(() => _processing = false);
      }
    }
  }

  /// Dialog pembaruan progres.
  Future<void> _updateProgress(
    List<OrderProgressUpdate> updates,
  ) async {
    if (_processing) return;

    final previousProgress = updates.isEmpty
        ? 0
        : updates.first.progressPercent;

    var selectedProgress = previousProgress;
    final noteController = TextEditingController();

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              final canSave =
                  selectedProgress > previousProgress &&
                  noteController.text.trim().length >= 3;

              return AlertDialog(
                title: const Text('Perbarui Progres'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$selectedProgress%',
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2563EB),
                        ),
                      ),
                      Slider(
                        value: selectedProgress.toDouble(),
                        min: previousProgress.toDouble(),
                        max: 100,
                        divisions: 100 - previousProgress == 0
                            ? null
                            : 100 - previousProgress,
                        label: '$selectedProgress%',
                        onChanged: previousProgress >= 100
                            ? null
                            : (value) {
                                setDialogState(() {
                                  selectedProgress = value.round();
                                });
                              },
                      ),
                      Text(
                        _progressLabel(selectedProgress),
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: noteController,
                        maxLength: 500,
                        maxLines: 4,
                        onChanged: (_) {
                          setDialogState(() {});
                        },
                        decoration: const InputDecoration(
                          labelText: 'Catatan aktivitas',
                          hintText:
                              'Jelaskan pekerjaan yang sudah dilakukan...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const Text(
                        'Progres 100% tidak otomatis menyelesaikan '
                        'pesanan. Anda tetap harus mengirim hasil pekerjaan.',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () =>
                        Navigator.pop(dialogContext, false),
                    child: const Text('Batal'),
                  ),
                  ElevatedButton(
                    onPressed: canSave
                        ? () => Navigator.pop(dialogContext, true)
                        : null,
                    child: const Text('Simpan Progres'),
                  ),
                ],
              );
            },
          );
        },
      );

      if (confirmed != true || !mounted) return;

      setState(() => _processing = true);

      try {
        await OrderProgressRepository.instance.updateProgress(
          orderId: widget.orderId,
          progressPercent: selectedProgress,
          activityNote: noteController.text.trim(),
        );

        if (!mounted) return;

        _message('Progres pekerjaan berhasil diperbarui.');
      } catch (error) {
        _message(
          'Gagal memperbarui progres: $error',
          error: true,
        );
      } finally {
        if (mounted) {
          setState(() => _processing = false);
        }
      }
    } finally {
      noteController.dispose();
    }
  }

  /// Memilih dan mengirim file hasil pekerjaan.
  Future<void> _submitDeliverable() async {
    if (_processing) return;

    final noteController = TextEditingController();
    PlatformFile? selectedFile;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Kirim Hasil Pekerjaan'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pilih file hasil pekerjaan untuk diperiksa Client.',
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final file = await FilePicker.pickFile(
                          type: FileType.custom,
                          allowedExtensions: [
                            'pdf',
                            'png',
                            'jpg',
                            'jpeg',
                            'webp',
                          ],
                        );

                        if (file != null) {
                          setDialogState(() => selectedFile = file);
                        }
                      },
                      icon: const Icon(Icons.attach_file),
                      label: const Text('Pilih File'),
                    ),
                    if (selectedFile != null) ...[
                      const SizedBox(height: 8),
                      Text(selectedFile!.name),
                    ],
                    const SizedBox(height: 16),
                    TextField(
                      controller: noteController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Catatan untuk Client',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'PDF, PNG, JPG, WEBP. Maksimal 10 MB.',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: selectedFile == null
                      ? null
                      : () => Navigator.pop(dialogContext, true),
                  child: const Text('Kirim Hasil'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed != true || !mounted || selectedFile == null) {
      noteController.dispose();
      return;
    }

    setState(() => _processing = true);

    try {
      final file = selectedFile!;
      final bytes = await file.readAsBytes();

      if (bytes.isEmpty) {
        throw Exception('File kosong atau tidak dapat dibaca.');
      }

      if (bytes.length > 10 * 1024 * 1024) {
        throw Exception('Ukuran file maksimal 10 MB.');
      }

      await SellerOrderRepository.instance.submitDeliverable(
        orderId: widget.orderId,
        fileBytes: bytes,
        fileName: file.name,
        note: noteController.text,
      );

      if (!mounted) return;

      _refreshOrder();
      _message('Hasil pekerjaan berhasil dikirim kepada Client.');
    } catch (error) {
      _message('Gagal mengirim hasil pekerjaan: $error', error: true);
    } finally {
      noteController.dispose();

      if (mounted) {
        setState(() => _processing = false);
      }
    }
  }

  Widget _infoItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF172554),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressSection(String status) {
    final canUpdate = [
      'in_progress',
      'revision_requested',
    ].contains(status);

    return StreamBuilder<List<OrderProgressUpdate>>(
      stream: _progressStream,
      builder: (context, snapshot) {
        final updates = snapshot.data ?? [];
        final latest = updates.isEmpty ? null : updates.first;
        final progress = latest?.progressPercent ?? 0;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFDBEAFE),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.trending_up_rounded,
                    color: Color(0xFF2563EB),
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Progres Pekerjaan',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Progres saat ini'),
                  Text(
                    '$progress%',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2563EB),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: progress / 100,
                  minHeight: 10,
                  backgroundColor: const Color(0xFFE2E8F0),
                  color: const Color(0xFF16A34A),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                latest == null
                    ? 'Belum ada pembaruan progres.'
                    : _progressLabel(progress),
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF64748B),
                ),
              ),
              if (latest != null) ...[
                const SizedBox(height: 16),
                const Text(
                  'Aktivitas terakhir',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  latest.activityNote,
                  style: const TextStyle(height: 1.5),
                ),
              ],
              if (snapshot.hasError) ...[
                const SizedBox(height: 10),
                const Text(
                  'Gagal memuat riwayat progres.',
                  style: TextStyle(color: Colors.red),
                ),
              ],
              if (snapshot.connectionState == ConnectionState.waiting &&
                  updates.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: LinearProgressIndicator(),
                ),
              const Divider(height: 28),
              const Text(
                'Riwayat aktivitas',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              if (updates.isEmpty)
                const Text(
                  'Belum ada aktivitas yang dicatat.',
                  style: TextStyle(color: Colors.grey),
                )
              else
                ...updates.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle,
                          size: 18,
                          color: Color(0xFF16A34A),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${item.progressPercent}% — '
                                '${_progressLabel(item.progressPercent)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.activityNote,
                                style: const TextStyle(
                                  fontSize: 13,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _formatDate(item.createdAt),
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (canUpdate) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _processing || progress >= 100
                        ? null
                        : () => _updateProgress(updates),
                    icon: const Icon(Icons.edit_rounded),
                    label: const Text('Perbarui Progres'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetail(SellerIncomingOrder order) {
    final status = order.status.toLowerCase();

    final isPending = status == 'pending';
    final isAccepted = status == 'accepted';

    final canSubmit = [
      'in_progress',
      'revision_requested',
    ].contains(status);

    final canChat = [
      'accepted',
      'in_progress',
      'revision_requested',
      'pending_review',
    ].contains(status);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Informasi Pesanan',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF172554),
                ),
              ),
              const SizedBox(height: 20),
              _infoItem('Nama Layanan', order.serviceName),
              _infoItem('Nama Klien', order.clientName),
              _infoItem('Harga Kesepakatan', _formatRupiah(order.price)),
              _infoItem('Tanggal Pesanan', _formatDate(order.orderDate)),
              _infoItem(
                'Tenggat Waktu',
                order.deadline == null
                    ? 'Belum ditentukan'
                    : _formatDate(order.deadline!),
              ),
              _infoItem('Status', order.status),
              const Divider(height: 24),
              const Text(
                'Deskripsi Kebutuhan',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF172554),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                order.description.isEmpty
                    ? 'Klien belum memberikan deskripsi.'
                    : order.description,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  color: Color(0xFF475569),
                ),
              ),
            ],
          ),
        ),

        if (isPending) ...[
          const SizedBox(height: 24),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: _processing
                  ? null
                  : () => _updateStatus(order, 'accepted'),
              child: const Text('Terima Pesanan'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 50,
            child: OutlinedButton(
              onPressed: _processing
                  ? null
                  : () => _updateStatus(order, 'rejected'),
              child: const Text('Tolak Pesanan'),
            ),
          ),
        ],

        if (isAccepted) ...[
          const SizedBox(height: 24),
          SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _processing ? null : () => _startOrder(order),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Mulai Pekerjaan'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],

        if ([
          'in_progress',
          'revision_requested',
          'pending_review',
        ].contains(status)) ...[
          const SizedBox(height: 24),
          _buildProgressSection(status),
        ],

        if (status == 'pending_review') ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7E6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.hourglass_top, color: Colors.orange),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Hasil pekerjaan sudah dikirim. '
                    'Sekarang menunggu pemeriksaan Client. '
                    'Anda dapat melihat riwayat progres, tetapi belum '
                    'dapat mengirim hasil baru sampai Client meminta revisi.',
                    style: TextStyle(height: 1.5),
                  ),
                ),
              ],
            ),
          ),
        ],

        if (canSubmit) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFDBEAFE)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.upload_file,
                      color: Color(0xFF2563EB),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Pengiriman Hasil Pekerjaan',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Unggah hasil pekerjaan setelah pekerjaan siap '
                  'diperiksa Client.',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _processing ? null : _submitDeliverable,
                    icon: const Icon(Icons.send_rounded),
                    label: const Text('Kirim Hasil Pekerjaan'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        if (canChat) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _openingChat ? null : () => _openChat(order),
              icon: _openingChat
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.chat_rounded),
              label: Text(
                _openingChat ? 'Membuka Chat...' : 'Chat Klien',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],

        if (_processing) ...[
          const SizedBox(height: 16),
          const Center(child: CircularProgressIndicator()),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text(
          'Detail Pesanan',
          style: TextStyle(
            color: Color(0xFF172554),
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(
          color: Color(0xFF172554),
        ),
        elevation: 0,
      ),
      body: FutureBuilder<SellerIncomingOrder>(
        future: _orderFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 45,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 12),
                    const Text('Gagal memuat detail pesanan.'),
                    TextButton(
                      onPressed: _refreshOrder,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final order = snapshot.data;

          if (order == null) {
            return const Center(
              child: Text('Pesanan tidak ditemukan.'),
            );
          }

          return _buildDetail(order);
        },
      ),
    );
  }
}