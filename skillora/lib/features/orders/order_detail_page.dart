import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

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
import '../order/widgets/file_row.dart';

import '../chat/chat_repository.dart';
import '../chat/chat_detail_page.dart';

import 'order_status_chip.dart';
import 'result_page.dart';
import 'review_page.dart';
import 'revision_form_page.dart';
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

  bool _openingChat = false;
  bool _creatingPayment = false;

  @override
  void initState() {
    super.initState();
    _loadOrder();
  }

  void _loadOrder() {
    _orderFuture =
        OrderRepository.instance.fetchOrderById(widget.orderId);
  }

  void _retryLoad() {
    setState(_loadOrder);
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }

  // Membuat transaksi QRIS melalui Supabase Edge Function.
  // Batas waktu 30 detik mencegah UI terus menunggu tanpa batas.
  Future<void> _createPayment(PlacedOrder order) async {
    if (_creatingPayment) return;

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

      if (mounted) {
        _retryLoad();
      }
    } on TimeoutException {
      _showMessage(
        'Permintaan melewati 30 detik. Transaksi mungkin sedang diproses '
        'oleh server. Periksa status pembayaran sebelum mencoba kembali.',
      );

      if (mounted) {
        _retryLoad();
      }
    } catch (e) {
      _showMessage('Gagal membuat pembayaran: $e');

      if (mounted) {
        _retryLoad();
      }
    } finally {
      if (mounted) {
        setState(() => _creatingPayment = false);
      }
    }
  }

  // Membuka QRIS dari transaksi yang sudah tersimpan.
  Future<void> _showExistingQris(PlacedOrder order) async {
    if (_creatingPayment) return;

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

      if (mounted) {
        _retryLoad();
      }
    } catch (e) {
      _showMessage('Gagal menampilkan QRIS: $e');
    } finally {
      if (mounted) {
        setState(() => _creatingPayment = false);
      }
    }
  }

  // Dialog QRIS.
  // Menggunakan Dialog, bukan AlertDialog, untuk menghindari konflik
  // intrinsic dimensions dengan LayoutBuilder pada QrImageView.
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
                      child: SizedBox(
                        width: 210,
                        height: 210,
                        child: QrImageView(
                          data: qrString,
                          version: QrVersions.auto,
                          size: 210,
                          backgroundColor: Colors.white,
                          errorCorrectionLevel: QrErrorCorrectLevel.M,
                        ),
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

  // Membuka percakapan Client dengan Seller.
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
          await ChatRepository.instance.getOrCreateConversation(
        order.id,
      );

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
      _showMessage(
        'Gagal membuka percakapan: ${e.toString()}',
      );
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

    if (mounted) {
      _retryLoad();
    }
  }

  Future<void> _finish(
    BuildContext context,
    PlacedOrder order,
  ) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Selesaikan pesanan?',
              style: AppText.sectionTitle,
            ),
            const SizedBox(height: 6),
            Text(
              'Pastikan hasil sudah sesuai. Setelah diselesaikan, '
              'kamu tidak bisa mengajukan revisi lagi.',
              style: AppText.body,
            ),
            const SizedBox(height: 18),
            PrimaryButton(
              label: 'YA, SELESAIKAN',
              onPressed: () => Navigator.pop(ctx, true),
            ),
            const SizedBox(height: 8),
            Center(
              child: AppTextLink(
                label: 'Batal',
                onTap: () => Navigator.pop(ctx, false),
              ),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      _showMessage(
        'Integrasi penyelesaian pesanan ke Supabase '
        'akan dikerjakan pada tahap berikutnya.',
      );
    }
  }

  // Informasi status pembayaran.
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
          Icon(
            icon,
            color: color,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Status pembayaran',
                  style: AppText.subtitle.copyWith(
                    fontSize: 10.5,
                  ),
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
                child: Center(
                  child: CircularProgressIndicator(),
                ),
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

  Widget _buildDetail(
    BuildContext context,
    PlacedOrder order,
  ) {
    final s = order.service;
    final status = order.status;
    final paymentStatus = order.paymentStatus.toLowerCase();

    final canChat = status != OrderStatus.menunggu;
    final isPaid = paymentStatus == 'paid';
    final isPaymentPending = paymentStatus == 'pending';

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
                  OrderStatus.dikerjakan when !isPaid => [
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
                  OrderStatus.dikerjakan => [
                      PrimaryButton(
                        label: 'SELESAIKAN PESANAN',
                        onPressed: () => _finish(context, order),
                      ),
                      const SizedBox(height: 10),
                      SecondaryButton(
                        label: 'AJUKAN REVISI',
                        tonal: true,
                        onPressed: () => Navigator.push(
                          context,
                          appRoute(
                            RevisionFormPage(order: order),
                          ),
                        ),
                      ),
                    ],
                  OrderStatus.revisi => [
                      const SecondaryButton(
                        label: 'LIHAT STATUS REVISI',
                        tonal: true,
                        onPressed: null,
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
          if (!order.reviewed && status == OrderStatus.selesai)
            Text(
              'Beri ulasan setelah pesanan/revisi selesai.',
              style: AppText.subtitle.copyWith(
                fontSize: 10.5,
              ),
            ),
          if (status == OrderStatus.dikerjakan && !isPaid)
            Text(
              isPaymentPending
                  ? 'Selesaikan pembayaran agar Seller dapat memulai pekerjaan.'
                  : 'Lakukan pembayaran terlebih dahulu agar pekerjaan dapat dimulai.',
              style: AppText.subtitle.copyWith(
                fontSize: 10.5,
              ),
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
                  style: AppText.label.copyWith(
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${s.seller} • '
                        '${formatTanggalPendek(order.deadline)}',
                        style: AppText.subtitle.copyWith(
                          fontSize: 11,
                        ),
                      ),
                    ),
                    Text(
                      order.price == null
                          ? 'Menunggu harga'
                          : formatRupiah(order.price!),
                      style: AppText.label.copyWith(
                        fontSize: 11.5,
                      ),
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
          child: Text(
            'Status pesanan',
            style: AppText.sectionTitle,
          ),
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

        // Informasi pembayaran.
        Reveal(
          index: 3,
          child: Text(
            'Informasi pembayaran',
            style: AppText.sectionTitle,
          ),
        ),
        const SizedBox(height: 10),
        Reveal(
          index: 4,
          child: _buildPaymentInfo(order),
        ),
        const SizedBox(height: 22),

        // Hasil pesanan.
        Reveal(
          index: 5,
          child: Text(
            'Hasil pesanan',
            style: AppText.sectionTitle,
          ),
        ),
        const SizedBox(height: 10),
        Reveal(
          index: 6,
          child: order.result == null
              ? Container(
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
                )
              : Pressable(
                  onTap: () => Navigator.push(
                    context,
                    appRoute(ResultPage(order: order)),
                  ),
                  scale: 0.98,
                  child: FileRow(
                    file: order.result!,
                    trailing: const Icon(
                      Icons.arrow_downward_rounded,
                      size: 18,
                      color: AppColors.navyDeep,
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 12),

        // Komunikasi Client dan Seller.
        Reveal(
          index: 7,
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
                      style: AppText.label.copyWith(
                        fontSize: 11.5,
                      ),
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
                onTap: _openingChat
                    ? null
                    : () => _openChat(order),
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
                              style: AppText.label.copyWith(
                                fontSize: 12,
                              ),
                            ),
                            if (!canChat)
                              Text(
                                'Tersedia setelah pesanan diterima',
                                style: AppText.subtitle.copyWith(
                                  fontSize: 10,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (_openingChat)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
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