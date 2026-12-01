import 'package:flutter/material.dart';

import '../../core/motion/reveal.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/flow_scaffold.dart';
import 'edit_order_page.dart';
import 'order_model.dart';
import 'order_repository.dart';
import 'order_sent_page.dart';
import 'placed_order.dart';

/// Layar 14: ringkasan sebelum pesanan dikirim.
class OrderSummaryPage extends StatefulWidget {
  const OrderSummaryPage({super.key, required this.draft});

  final OrderDraft draft;

  @override
  State<OrderSummaryPage> createState() => _OrderSummaryPageState();
}

class _OrderSummaryPageState extends State<OrderSummaryPage> {
  static const _amber = Color(0xFFC98512);

  late OrderDraft _draft = widget.draft;
  bool _sending = false;

  Future<void> _edit() async {
    final result = await Navigator.push<OrderDraft>(
      context,
      MaterialPageRoute(
        builder: (_) => EditOrderPage(draft: _draft),
      ),
    );

    if (result != null && mounted) {
      setState(() => _draft = result);
    }
  }

  Future<void> _send() async {
    if (_sending) return;

    setState(() => _sending = true);

    try {
      final service = _draft.service;
      final providerId = service.sellerUserId;

      if (providerId == null || providerId.isEmpty) {
        throw Exception(
          'Identitas Seller tidak ditemukan. Silakan kembali ke marketplace.',
        );
      }

      final orderId = await OrderRepository.instance.createOrder(
        serviceId: service.id,
        providerId: providerId,
        description: _draft.message,
        deadline: _draft.deadline,
        agreedPrice: service.price,
      );

      if (!mounted) return;

      final order = PlacedOrder(
        id: orderId,
        service: service,
        status: OrderStatus.menunggu,
        message: _draft.message,
        deadline: _draft.deadline,
        price: service.price,
        attachments: _draft.attachments,
      );

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OrderSentPage(order: order),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = _draft.service;

    return FlowScaffold(
      title: 'Ringkasan pesanan',
      subtitle: 'Periksa kembali sebelum dikirim',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SecondaryButton(
            label: 'EDIT PESANAN',
            onPressed: _sending ? null : _edit,
          ),
          const SizedBox(height: 10),
          PrimaryButton(
            label: 'KIRIM PESANAN',
            loading: _sending,
            onPressed: _sending ? null : _send,
          ),
        ],
      ),
      children: [
        Reveal(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: AppColors.navyDeep,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    service.icon,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.title,
                        style: AppText.label.copyWith(fontSize: 13.5),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        service.seller,
                        style: AppText.subtitle.copyWith(fontSize: 11),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.mist,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Menunggu',
                          style: AppText.label.copyWith(
                            fontSize: 10,
                            color: AppColors.navyDeep,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        Reveal(
          index: 1,
          child: Text(
            'Detail pesanan',
            style: AppText.sectionTitle,
          ),
        ),
        const SizedBox(height: 10),
        Reveal(
          index: 2,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(14),
            ),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pesan jasa',
                    style: AppText.subtitle.copyWith(fontSize: 11),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _draft.message,
                    style: AppText.label.copyWith(
                      fontSize: 12.5,
                      height: 1.45,
                    ),
                  ),
                  const _Rule(),
                  _KeyValue(
                    label: 'Estimasi deadline',
                    value: formatTanggal(_draft.deadline),
                  ),
                  const _Rule(),
                  Text(
                    'Lampiran',
                    style: AppText.subtitle.copyWith(fontSize: 11),
                  ),
                  const SizedBox(height: 6),
                  if (_draft.attachments.isEmpty)
                    Text(
                      'Tidak ada lampiran',
                      style: AppText.body.copyWith(fontSize: 12),
                    )
                  else
                    for (final file in _draft.attachments)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                file.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.label.copyWith(fontSize: 12),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              formatUkuranFile(file.sizeBytes),
                              style: AppText.subtitle.copyWith(fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                  const _Rule(),
                  _KeyValue(
                    label: 'Harga',
                    value: formatRupiah(service.price),
                    valueColor: _amber,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Reveal(
          index: 3,
          child: Container(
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
                  'Selanjutnya',
                  style: AppText.label.copyWith(fontSize: 11.5),
                ),
                const SizedBox(height: 3),
                Text(
                  'Pesanan akan dikirim kepada penyedia jasa untuk ditinjau.',
                  style: AppText.subtitle.copyWith(
                    fontSize: 11.5,
                    color: AppColors.navyDeep,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Divider(
          height: 1,
          thickness: 1,
          color: AppColors.fieldBorder.withValues(alpha: 0.35),
        ),
      );
}

class _KeyValue extends StatelessWidget {
  const _KeyValue({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppText.subtitle.copyWith(fontSize: 11.5),
          ),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: Text(
            value,
            key: ValueKey(value),
            style: AppText.label.copyWith(
              fontSize: 12,
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}