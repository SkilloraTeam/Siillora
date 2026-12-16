import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/motion/reveal.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/flow_scaffold.dart';
import '../../core/widgets/pressable.dart';
import '../../core/motion/motion.dart';

import '../order/placed_order.dart';
import '../order/order_repository.dart';
import '../order/order_progress_repository.dart';
import '../order/order_deliverable_repository.dart';

import '../chat/chat_repository.dart';
import '../chat/chat_detail_page.dart';

import 'order_status_chip.dart';
import 'review_page.dart';
import 'status_timeline.dart';

class OrderDetailPage extends StatefulWidget {
  const OrderDetailPage({
    super.key,
    required this.orderId,
  });

  final String orderId;

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  late Future<PlacedOrder?> _orderFuture;
  late Future<List<OrderDeliverable>> _deliverablesFuture;
  late Stream<List<OrderProgressUpdate>> _progressStream;

  bool _openingChat = false;
  bool _creatingPayment = false;
  bool _reviewingDeliverable = false;

  @override
  void initState() {
    super.initState();
    _loadOrder();
    _loadDeliverables();

    _progressStream =
        OrderProgressRepository.instance.watchProgress(widget.orderId);
  }

  void _loadOrder() {
    _orderFuture =
        OrderRepository.instance.fetchOrderById(widget.orderId);
  }

  void _loadDeliverables() {
    _deliverablesFuture =
        OrderDeliverableRepository.instance.fetchDeliverables(widget.orderId);
  }

  void _retryLoad() {
    setState(() {
      _loadOrder();
      _loadDeliverables();
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // ============================================================
  // PEMBAYARAN QRIS
  // ============================================================

  Future<void> _createPayment(PlacedOrder order) async {
    if (_creatingPayment) return;

    if (order.status != OrderStatus.menungguPembayaran) {
      _showMessage(
        'Pembayaran hanya tersedia setelah hasil pekerjaan disetujui.',
      );
      return;
    }

    setState(() => _creatingPayment = true);

    try {
      final result = await OrderRepository.instance
          .createPayment(order.id)
          .timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw TimeoutException(
            'Server membutuhkan waktu terlalu lama untuk merespons.',
          );
        },
      );

      if (!mounted) return;

      final qrString = result['qris_string']?.toString();

      if (qrString == null || qrString.isEmpty) {
        _showMessage(
          'Transaksi berhasil dibuat, tetapi data QRIS tidak ditemukan. '
          'Periksa status pembayaran sebelum mencoba kembali.',
        );
        _retryLoad();
        return;
      }

      await _showQrisDialog(
        qrString: qrString,
        amount: order.price ?? 0,
      );

      if (mounted) _retryLoad();
    } on TimeoutException {
      _showMessage(
        'Permintaan melewati 30 detik. Transaksi mungkin sedang '
        'diproses oleh server. Periksa status pembayaran.',
      );

      if (mounted) _retryLoad();
    } catch (e) {
      _showMessage('Gagal membuat pembayaran: $e');

      if (mounted) _retryLoad();
    } finally {
      if (mounted) {
        setState(() => _creatingPayment = false);
      }
    }
  }

  Future<void> _showExistingQris(PlacedOrder order) async {
    if (_creatingPayment) return;

    if (order.status != OrderStatus.menungguPembayaran) {
      _showMessage('Pesanan belum memasuki tahap pembayaran.');
      return;
    }

    final qrString = order.qrisString;

    if (qrString == null || qrString.isEmpty) {
      _showMessage(
        'Data QRIS tidak ditemukan. Periksa transaksi pembayaran.',
      );
      return;
    }

    setState(() => _creatingPayment = true);

    try {
      await _showQrisDialog(
        qrString: qrString,
        amount: order.price ?? 0,
      );

      if (mounted) _retryLoad();
    } catch (e) {
      _showMessage('Gagal menampilkan QRIS: $e');
    } finally {
      if (mounted) {
        setState(() => _creatingPayment = false);
      }
    }
  }

  Future<void> _showQrisDialog({
    required String qrString,
    required num amount,
  }) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: AppColors.surface,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: SizedBox(
            width: 320,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Pembayaran QRIS',
                    style: AppText.sectionTitle.copyWith(fontSize: 21),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Scan kode QR berikut menggunakan aplikasi '
                    'pembayaran yang mendukung QRIS.',
                    textAlign: TextAlign.center,
                    style: AppText.body,
                  ),
                  const SizedBox(height: 22),
                  Container(
                    width: 240,
                    height: 240,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: QrImageView(
                        data: qrString,
                        version: QrVersions.auto,
                        size: 210,
                        backgroundColor: Colors.white,
                        errorCorrectionLevel: QrErrorCorrectLevel.M,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Nominal: ${formatRupiah(amount.toInt())}',
                    style: AppText.label,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Status pembayaran akan diperbarui setelah '
                    'Midtrans memverifikasi transaksi.',
                    textAlign: TextAlign.center,
                    style: AppText.subtitle.copyWith(fontSize: 11),
                  ),
                  const SizedBox(height: 18),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('TUTUP'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // REVIEW HASIL PEKERJAAN
  // ============================================================

  Future<void> _openDeliverable(OrderDeliverable deliverable) async {
    if (deliverable.downloadUrl.isEmpty) {
      _showMessage('Link file tidak tersedia. Muat ulang halaman.');
      return;
    }

    try {
      final opened = await launchUrl(
        Uri.parse(deliverable.downloadUrl),
        mode: LaunchMode.externalApplication,
      );

      if (!opened) {
        _showMessage('File tidak dapat dibuka.');
      }
    } catch (e) {
      _showMessage('Gagal membuka file: $e');
    }
  }

  Future<void> _reviewDeliverable(
    OrderDeliverable deliverable, {
    required String decision,
  }) async {
    if (_reviewingDeliverable) return;

    String? revisionNote;

    if (decision == 'revision_requested') {
      final controller = TextEditingController();

      final result = await showDialog<String>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Minta Revisi'),
            content: TextField(
              controller: controller,
              maxLines: 4,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Catatan revisi',
                hintText: 'Jelaskan bagian yang perlu diperbaiki...',
                border: OutlineInputBorder(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                onPressed: () {
                  if (controller.text.trim().length < 3) return;
                  Navigator.pop(
                    dialogContext,
                    controller.text.trim(),
                  );
                },
                child: const Text('Kirim Revisi'),
              ),
            ],
          );
        },
      );

      controller.dispose();

      if (result == null) return;
      revisionNote = result;
    } else {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Setujui Hasil Pekerjaan?'),
          content: const Text(
            'Apakah Anda yakin hasil pekerjaan sudah sesuai? '
            'Setelah disetujui, pesanan akan masuk ke tahap pembayaran.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Periksa Lagi'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Setujui Hasil'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;
    }

    if (!mounted) return;

    setState(() => _reviewingDeliverable = true);

    try {
      await OrderDeliverableRepository.instance.reviewDeliverable(
        deliverableId: deliverable.id,
        decision: decision,
        revisionNote: revisionNote,
      );

      if (!mounted) return;

      if (decision == 'approved') {
        _showMessage(
          'Hasil pekerjaan disetujui. Silakan lanjutkan pembayaran.',
        );
      } else {
        _showMessage(
          'Permintaan revisi berhasil dikirim kepada Seller.',
        );
      }

      _retryLoad();
    } catch (e) {
      _showMessage('Gagal memproses review: $e');
    } finally {
      if (mounted) {
        setState(() => _reviewingDeliverable = false);
      }
    }
  }

  String _deliverableStatusLabel(String status) {
    switch (status) {
      case 'pending_review':
        return 'Menunggu pemeriksaan';
      case 'approved':
        return 'Disetujui';
      case 'revision_requested':
        return 'Revisi diminta';
      default:
        return status;
    }
  }

  Color _deliverableStatusColor(String status) {
    switch (status) {
      case 'approved':
        return Colors.green;
      case 'revision_requested':
        return Colors.deepOrange;
      default:
        return Colors.orange;
    }
  }

  Widget _buildDeliverablesSection(PlacedOrder order) {
    return FutureBuilder<List<OrderDeliverable>>(
      future: _deliverablesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Gagal memuat hasil pekerjaan.',
                style: AppText.body,
              ),
              TextButton.icon(
                onPressed: () {
                  setState(_loadDeliverables);
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            ],
          );
        }

        final deliverables = snapshot.data ?? [];

        if (deliverables.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Belum ada hasil dari penyedia jasa.',
              style: AppText.body,
            ),
          );
        }

        return Column(
          children: [
            for (final deliverable in deliverables)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.mist),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Pressable(
                      onTap: () => _openDeliverable(deliverable),
                      scale: 0.98,
                      child: Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.mist,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.insert_drive_file_outlined,
                              color: AppColors.navyDeep,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  deliverable.fileName,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.label.copyWith(fontSize: 12),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Versi ${deliverable.version} • '
                                  '${formatTanggalPendek(deliverable.createdAt)}',
                                  style: AppText.subtitle.copyWith(
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.open_in_new_rounded,
                            color: AppColors.navyDeep,
                          ),
                        ],
                      ),
                    ),
                    if (deliverable.sellerNote.trim().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Catatan Seller',
                        style: AppText.label.copyWith(fontSize: 11),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        deliverable.sellerNote,
                        style: AppText.body.copyWith(fontSize: 12),
                      ),
                    ],
                    const Divider(height: 24),
                    Row(
                      children: [
                        Icon(
                          Icons.circle,
                          size: 9,
                          color: _deliverableStatusColor(
                            deliverable.reviewStatus,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            _deliverableStatusLabel(
                              deliverable.reviewStatus,
                            ),
                            style: AppText.label.copyWith(
                              fontSize: 11,
                              color: _deliverableStatusColor(
                                deliverable.reviewStatus,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (deliverable.revisionNote != null &&
                        deliverable.revisionNote!.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Text(
                          'Catatan revisi: ${deliverable.revisionNote}',
                          style: AppText.body.copyWith(fontSize: 11),
                        ),
                      ),
                    ],
                    if (order.status == OrderStatus.menungguReview &&
                        deliverable.reviewStatus == 'pending_review') ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _reviewingDeliverable
                              ? null
                              : () => _reviewDeliverable(
                                    deliverable,
                                    decision: 'approved',
                                  ),
                          icon: const Icon(Icons.check_circle_outline),
                          label: const Text('Setujui Hasil'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _reviewingDeliverable
                              ? null
                              : () => _reviewDeliverable(
                                    deliverable,
                                    decision: 'revision_requested',
                                  ),
                          icon: const Icon(Icons.edit_note_rounded),
                          label: const Text('Minta Revisi'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  // ============================================================
  // CHAT
  // ============================================================

  Future<void> _openChat(PlacedOrder order) async {
    if (order.status == OrderStatus.menunggu) {
      _showMessage(
        'Chat tersedia setelah pesanan diterima oleh penyedia jasa.',
      );
      return;
    }

    if (_openingChat) return;

    setState(() => _openingChat = true);

    try {
      final conversationId =
          await ChatRepository.instance.getOrCreateConversation(order.id);

      final conversations =
          await ChatRepository.instance.fetchConversations();

      final conversation = conversations.firstWhere(
        (item) => item.id == conversationId,
      );

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatDetailPage(
            chatConversation: conversation,
          ),
        ),
      );
    } catch (e) {
      _showMessage('Gagal membuka percakapan: $e');
    } finally {
      if (mounted) {
        setState(() => _openingChat = false);
      }
    }
  }

  Future<void> _review(
    BuildContext context,
    PlacedOrder order,
  ) async {
    await Navigator.push<bool>(
      context,
      appRoute<bool>(ReviewPage(order: order)),
    );

    if (mounted) _retryLoad();
  }

  // ============================================================
  // PROGRES PEKERJAAN
  // ============================================================

  String _progressLabel(int progress) {
    if (progress == 0) return 'Belum dimulai';
    if (progress < 25) return 'Persiapan';
    if (progress < 50) return 'Tahap awal pengerjaan';
    if (progress < 75) return 'Pengerjaan';
    if (progress < 100) return 'Penyelesaian';
    return 'Siap diperiksa';
  }

  String _formatProgressDate(DateTime date) {
    final local = date.toLocal();

    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildProgressSection() {
    return StreamBuilder<List<OrderProgressUpdate>>(
      stream: _progressStream,
      builder: (context, snapshot) {
        final updates = snapshot.data ?? [];
        final latest = updates.isEmpty ? null : updates.first;
        final progress = latest?.progressPercent ?? 0;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.mist),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.trending_up_rounded,
                    color: AppColors.navyDeep,
                    size: 21,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Progres Pekerjaan',
                    style: AppText.label.copyWith(fontSize: 14),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Progres saat ini', style: AppText.body),
                  Text(
                    '$progress%',
                    style: AppText.sectionTitle.copyWith(
                      fontSize: 25,
                      color: AppColors.navyDeep,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: progress / 100,
                  minHeight: 10,
                  backgroundColor: AppColors.mist,
                  color: Colors.green,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                latest == null
                    ? 'Belum ada pembaruan progres.'
                    : _progressLabel(progress),
                style: AppText.subtitle.copyWith(fontSize: 11),
              ),
              const Divider(height: 28),
              Text(
                'Riwayat aktivitas',
                style: AppText.label.copyWith(fontSize: 12),
              ),
              const SizedBox(height: 14),
              if (snapshot.hasError)
                Text(
                  'Gagal memuat riwayat progres. Silakan coba kembali.',
                  style: AppText.subtitle.copyWith(
                    color: Colors.red,
                    fontSize: 11,
                  ),
                )
              else if (snapshot.connectionState == ConnectionState.waiting &&
                  updates.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (updates.isEmpty)
                Text(
                  'Belum ada aktivitas yang dicatat oleh Seller.',
                  style: AppText.subtitle.copyWith(fontSize: 11),
                )
              else
                ...updates.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 19,
                          color: Colors.green,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${item.progressPercent}% - '
                                '${_progressLabel(item.progressPercent)}',
                                style: AppText.label.copyWith(fontSize: 12),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                item.activityNote,
                                style: AppText.body.copyWith(fontSize: 12),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                _formatProgressDate(item.createdAt),
                                style: AppText.subtitle.copyWith(fontSize: 10),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (latest != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'Pembaruan terbaru',
                    style: AppText.subtitle.copyWith(fontSize: 10),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // STATUS PEMBAYARAN
  // ============================================================

  Widget _buildPaymentInfo(PlacedOrder order) {
    final paymentStatus = order.paymentStatus.toLowerCase();

    String label;
    IconData icon;
    Color color;

    switch (paymentStatus) {
      case 'paid':
        label = 'Pembayaran berhasil';
        icon = Icons.check_circle_rounded;
        color = Colors.green;
      case 'pending':
        label = 'Menunggu pembayaran';
        icon = Icons.hourglass_top_rounded;
        color = Colors.orange;
      case 'failed':
        label = 'Pembayaran gagal';
        icon = Icons.error_outline_rounded;
        color = Colors.red;
      case 'expired':
        label = 'Pembayaran kedaluwarsa';
        icon = Icons.timer_off_rounded;
        color = Colors.red;
      case 'refunded':
        label = 'Pembayaran dikembalikan';
        icon = Icons.replay_rounded;
        color = Colors.blue;
      default:
        label = 'Belum dibayar';
        icon = Icons.account_balance_wallet_outlined;
        color = AppColors.navyDeep;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Status pembayaran',
                  style: AppText.subtitle.copyWith(fontSize: 10.5),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: AppText.label.copyWith(
                    fontSize: 12,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          if (paymentStatus == 'pending')
            const Icon(
              Icons.qr_code_2_rounded,
              color: AppColors.navyDeep,
              size: 24,
            ),
        ],
      ),
    );
  }

  // ============================================================
  // BUILD HALAMAN
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PlacedOrder?>(
      future: _orderFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const FlowScaffold(
            title: 'Detail pesanan',
            subtitle: 'Memuat informasi pesanan...',
            children: [
              Padding(
                padding: EdgeInsets.only(top: 60),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          );
        }

        if (snapshot.hasError) {
          return FlowScaffold(
            title: 'Detail pesanan',
            subtitle: 'Gagal memuat pesanan',
            children: [
              const SizedBox(height: 40),
              Center(
                child: Column(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 42,
                      color: AppColors.navyDeep,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Terjadi kesalahan saat mengambil data pesanan.',
                      style: AppText.subtitle,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _retryLoad,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            ],
          );
        }

        final order = snapshot.data;

        if (order == null) {
          return const FlowScaffold(
            title: 'Detail pesanan',
            subtitle: 'Pesanan tidak ditemukan',
            children: [
              Padding(
                padding: EdgeInsets.only(top: 40),
                child: Center(
                  child: Text(
                    'Pesanan tidak ditemukan atau kamu tidak memiliki '
                    'akses terhadap pesanan ini.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          );
        }

        return _buildDetail(context, order);
      },
    );
  }

  Widget _buildDetail(BuildContext context, PlacedOrder order) {
    final s = order.service;
    final status = order.status;
    final paymentStatus = order.paymentStatus.toLowerCase();

    final canChat = status != OrderStatus.menunggu;
    final isPaymentPending = paymentStatus == 'pending';

    final showPaymentInfo =
        status == OrderStatus.menungguPembayaran ||
        status == OrderStatus.selesai;

    final showProgress = [
      OrderStatus.dikerjakan,
      OrderStatus.menungguReview,
      OrderStatus.revisi,
      OrderStatus.menungguPembayaran,
      OrderStatus.selesai,
    ].contains(status);

    return FlowScaffold(
      title: 'Detail pesanan',
      subtitle: 'Order ID ${order.displayId}',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: child,
              ),
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.topCenter,
                children: [...previous, ?current],
              ),
              child: Column(
                key: ValueKey('$status-$paymentStatus'),
                mainAxisSize: MainAxisSize.min,
                children: switch (status) {
                  OrderStatus.menunggu => [
                      const PrimaryButton(
                        label: 'MENUNGGU KONFIRMASI SELLER',
                        onPressed: null,
                      ),
                    ],
                  OrderStatus.diterima => [
                      const PrimaryButton(
                        label: 'SELLER TELAH MENERIMA PESANAN',
                        onPressed: null,
                      ),
                    ],
                  OrderStatus.dikerjakan => [
                      const PrimaryButton(
                        label: 'PESANAN SEDANG DIKERJAKAN',
                        onPressed: null,
                      ),
                    ],
                  OrderStatus.menungguReview => [
                      const PrimaryButton(
                        label: 'HASIL MENUNGGU PEMERIKSAAN',
                        onPressed: null,
                      ),
                    ],
                  OrderStatus.revisi => [
                      const SecondaryButton(
                        label: 'SELLER SEDANG MENGERJAKAN REVISI',
                        tonal: true,
                        onPressed: null,
                      ),
                    ],
                  OrderStatus.menungguPembayaran => [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          PrimaryButton(
                            label: _creatingPayment
                                ? 'MEMPROSES PEMBAYARAN...'
                                : 'BAYAR DENGAN QRIS',
                            onPressed: _creatingPayment
                                ? null
                                : () {
                                    if (isPaymentPending) {
                                      _showExistingQris(order);
                                    } else {
                                      _createPayment(order);
                                    }
                                  },
                          ),
                          if (_creatingPayment)
                            const Positioned(
                              right: 20,
                              child: SizedBox(
                                width: 19,
                                height: 19,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  valueColor:
                                      AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  OrderStatus.selesai => [
                      if (order.reviewed)
                        const SecondaryButton(
                          label: 'ULASAN TERKIRIM',
                          tonal: true,
                          onPressed: null,
                        )
                      else
                        PrimaryButton(
                          label: 'BERI ULASAN',
                          onPressed: () => _review(context, order),
                        ),
                    ],
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (status == OrderStatus.menunggu)
            Text(
              'Pesanan sedang menunggu konfirmasi dari Seller.',
              style: AppText.subtitle.copyWith(fontSize: 10.5),
            ),
          if (status == OrderStatus.diterima)
            Text(
              'Seller telah menerima pesanan. Pekerjaan akan segera dimulai.',
              style: AppText.subtitle.copyWith(fontSize: 10.5),
            ),
          if (status == OrderStatus.dikerjakan)
            Text(
              'Seller sedang mengerjakan pesanan. Pembayaran dilakukan '
              'setelah hasil pekerjaan disetujui.',
              style: AppText.subtitle.copyWith(fontSize: 10.5),
            ),
          if (status == OrderStatus.menungguReview)
            Text(
              'Periksa hasil pekerjaan yang telah dikirim oleh Seller.',
              style: AppText.subtitle.copyWith(fontSize: 10.5),
            ),
          if (status == OrderStatus.revisi)
            Text(
              'Seller sedang memperbaiki hasil berdasarkan permintaan revisi.',
              style: AppText.subtitle.copyWith(fontSize: 10.5),
            ),
          if (status == OrderStatus.menungguPembayaran)
            Text(
              isPaymentPending
                  ? 'Pembayaran QRIS sedang menunggu penyelesaian.'
                  : 'Hasil pekerjaan telah disetujui. Silakan lakukan '
                      'pembayaran untuk menyelesaikan pesanan.',
              style: AppText.subtitle.copyWith(fontSize: 10.5),
            ),
          if (!order.reviewed && status == OrderStatus.selesai)
            Text(
              'Beri ulasan setelah pembayaran dan pesanan selesai.',
              style: AppText.subtitle.copyWith(fontSize: 10.5),
            ),
        ],
      ),
      children: [
        // Informasi layanan.
        Reveal(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.title,
                  style: AppText.label.copyWith(fontSize: 13.5),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${s.seller} • '
                        '${formatTanggalPendek(order.deadline)}',
                        style: AppText.subtitle.copyWith(fontSize: 11),
                      ),
                    ),
                    Text(
                      order.price == null
                          ? 'Menunggu harga'
                          : formatRupiah(order.price!),
                      style: AppText.label.copyWith(fontSize: 11.5),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),

        // Status pesanan.
        Reveal(
          index: 1,
          child: Text('Status pesanan', style: AppText.sectionTitle),
        ),
        const SizedBox(height: 10),
        Reveal(
          index: 2,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusTimeline(stage: status.stage),
                const SizedBox(height: 14),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: OrderStatusChip(
                    key: ValueKey(status),
                    status: status,
                    label: status == OrderStatus.selesai
                        ? 'Pesanan selesai'
                        : status.detailLabel,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),

        // Progres pekerjaan.
        if (showProgress) ...[
          Reveal(
            index: 3,
            child: Text(
              'Progres pekerjaan',
              style: AppText.sectionTitle,
            ),
          ),
          const SizedBox(height: 10),
          Reveal(
            index: 4,
            child: _buildProgressSection(),
          ),
          const SizedBox(height: 22),
        ],

        // Hasil pekerjaan dan review Client.
        Reveal(
          index: 5,
          child: Text(
            'Hasil pekerjaan',
            style: AppText.sectionTitle,
          ),
        ),
        const SizedBox(height: 10),
        Reveal(
          index: 6,
          child: _buildDeliverablesSection(order),
        ),
        const SizedBox(height: 22),

        // Informasi pembayaran.
        if (showPaymentInfo) ...[
          Reveal(
            index: 7,
            child: Text(
              'Informasi pembayaran',
              style: AppText.sectionTitle,
            ),
          ),
          const SizedBox(height: 10),
          Reveal(
            index: 8,
            child: _buildPaymentInfo(order),
          ),
          const SizedBox(height: 22),
        ],

        // Komunikasi Client dan Seller.
        Reveal(
          index: 9,
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.mist,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Komunikasi',
                      style: AppText.label.copyWith(fontSize: 11.5),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Diskusikan progres langsung dengan penyedia jasa.',
                      style: AppText.subtitle.copyWith(
                        fontSize: 11.5,
                        color: AppColors.navyDeep,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Pressable(
                onTap: _openingChat ? null : () => _openChat(order),
                scale: 0.98,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Chat dengan ${s.seller}',
                              style: AppText.label.copyWith(fontSize: 12),
                            ),
                            if (!canChat)
                              Text(
                                'Tersedia setelah pesanan diterima',
                                style: AppText.subtitle.copyWith(fontSize: 10),
                              ),
                          ],
                        ),
                      ),
                      if (_openingChat)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: AppColors.navyDeep,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}