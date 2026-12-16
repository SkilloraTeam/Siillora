import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/motion/reveal.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/flow_scaffold.dart';
import '../../core/widgets/pressable.dart';
import '../order/order_deliverable_repository.dart';
import '../order/placed_order.dart';

/// Layar 24: hasil pesanan dan catatan dari penyedia jasa.
class ResultPage extends StatefulWidget {
  const ResultPage({super.key, required this.order});

  final PlacedOrder order;

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  late Future<List<OrderDeliverable>> _deliverablesFuture;

  @override
  void initState() {
    super.initState();
    _loadDeliverables();
  }

  void _loadDeliverables() {
    _deliverablesFuture = OrderDeliverableRepository.instance
        .fetchDeliverables(widget.order.id);
  }

  Future<void> _openFile(OrderDeliverable deliverable) async {
    final url = deliverable.downloadUrl;

    if (url == null || url.isEmpty) {
      _showMessage('Link file tidak tersedia. Coba muat ulang halaman.');
      return;
    }

    try {
      final uri = Uri.parse(url);
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened) {
        _showMessage('File tidak dapat dibuka.');
      }
    } catch (e) {
      _showMessage('Gagal membuka file: $e');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _reviewStatusLabel(String status) {
    switch (status) {
      case 'pending_review':
        return 'Menunggu review';
      case 'revision_requested':
        return 'Revisi diminta';
      case 'approved':
        return 'Disetujui';
      default:
        return status;
    }
  }

  Color _reviewStatusColor(String status) {
    switch (status) {
      case 'approved':
        return AppColors.navyDeep;
      case 'revision_requested':
        return Colors.deepOrange;
      default:
        return AppColors.textMuted;
    }
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();

    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year}';
  }

  Widget _buildDeliverableCard(OrderDeliverable deliverable, int index) {
    final extension = deliverable.fileName.contains('.')
        ? deliverable.fileName.split('.').last.toUpperCase()
        : 'FILE';

    final sellerNote = deliverable.sellerNote;
    final revisionNote = deliverable.revisionNote;

    return Reveal(
      index: index,
      child: Pressable(
        onTap: () => _openFile(deliverable),
        scale: 0.98,
        child: Container(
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
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.mist,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      extension,
                      style: AppText.label.copyWith(
                        fontSize: 10.5,
                        color: AppColors.navyDeep,
                      ),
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
                          style: AppText.label.copyWith(fontSize: 12.5),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Versi ${deliverable.version} • ${_formatDate(deliverable.createdAt)}',
                          style: AppText.subtitle.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.open_in_new_rounded,
                    size: 19,
                    color: AppColors.navyDeep,
                  ),
                ],
              ),

              if (sellerNote?.trim().isNotEmpty == true) ...[
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 10),
                Text(
                  'Catatan Seller',
                  style: AppText.label.copyWith(fontSize: 11),
                ),
                const SizedBox(height: 4),
                Text(
                  sellerNote!,
                  style: AppText.body.copyWith(
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],

              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.circle,
                    size: 8,
                    color: _reviewStatusColor(deliverable.reviewStatus),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      _reviewStatusLabel(deliverable.reviewStatus),
                      style: AppText.subtitle.copyWith(
                        fontSize: 11,
                        color: _reviewStatusColor(deliverable.reviewStatus),
                      ),
                    ),
                  ),
                ],
              ),

              if (revisionNote?.trim().isNotEmpty == true) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    'Catatan revisi: $revisionNote',
                    style: AppText.body.copyWith(
                      fontSize: 11,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDeliverablesSection() {
    return FutureBuilder<List<OrderDeliverable>>(
      future: _deliverablesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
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
              const SizedBox(height: 8),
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
          return Reveal(
            child: Text(
              'Belum ada hasil pekerjaan dari penyedia jasa.',
              style: AppText.body,
            ),
          );
        }

        return Column(
          children: [
            for (var i = 0; i < deliverables.length; i++)
              _buildDeliverableCard(deliverables[i], i),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final legacyFile = widget.order.result;

    return FlowScaffold(
      title: 'Hasil pesanan',
      subtitle: 'File akhir dari penyedia jasa',
      bottom: PrimaryButton(
        label: 'KEMBALI KE DETAIL PESANAN',
        onPressed: () => Navigator.maybePop(context),
      ),
      children: [
        Reveal(
          child: Text(
            'File hasil pekerjaan',
            style: AppText.label,
          ),
        ),
        const SizedBox(height: 12),
        _buildDeliverablesSection(),

        if (legacyFile != null) ...[
          const SizedBox(height: 16),
          Reveal(
            child: Text(
              'Lampiran sebelumnya',
              style: AppText.label,
            ),
          ),
          const SizedBox(height: 8),
          Reveal(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.insert_drive_file_outlined,
                    color: AppColors.navyDeep,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          legacyFile.name,
                          style: AppText.label.copyWith(fontSize: 12),
                        ),
                        Text(
                          '${legacyFile.ext} • ${formatUkuranFile(legacyFile.sizeBytes)}',
                          style: AppText.subtitle.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],

        const SizedBox(height: 22),
        Reveal(
          index: 1,
          child: Text(
            'Catatan penyedia jasa',
            style: AppText.label,
          ),
        ),
        const SizedBox(height: 8),
        Reveal(
          index: 2,
          child: Text(
            widget.order.providerNote ??
                'Penyedia jasa belum menambahkan catatan.',
            style: AppText.body.copyWith(
              color: AppColors.textPrimary,
              height: 1.6,
            ),
          ),
        ),
      ],
    );
  }
}