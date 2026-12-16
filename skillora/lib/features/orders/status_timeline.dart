import 'package:flutter/material.dart';

import '../../core/motion/motion.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';

/// Timeline enam tahap pesanan Skillora.
///
/// Revisi menggunakan tahap pemeriksaan yang sama dengan
/// pending_review. Status aktual tetap ditampilkan melalui chip.
class StatusTimeline extends StatelessWidget {
  const StatusTimeline({
    super.key,
    required this.stage,
  });

  static const labels = [
    'Menunggu',
    'Diterima',
    'Dikerjakan',
    'Pemeriksaan',
    'Pembayaran',
    'Selesai',
  ];

  /// Nilai stage: 0 sampai 5.
  final int stage;

  @override
  Widget build(BuildContext context) {
    final safeStage = stage.clamp(0, labels.length - 1);
    final still = reduceMotion(context);
    final duration = Duration(milliseconds: still ? 0 : 600);

    return Semantics(
      label: 'Status pesanan: ${labels[safeStage]}',
      child: LayoutBuilder(
        builder: (context, box) {
          final slot = box.maxWidth / labels.length;
          final trackWidth = slot * (labels.length - 1);

          return Stack(
            children: [
              // Garis penghubung antartitik.
              Positioned(
                left: slot / 2,
                top: 6,
                child: SizedBox(
                  width: trackWidth,
                  height: 2,
                  child: Stack(
                    children: [
                      Container(
                        color: AppColors.sky.withValues(alpha: 0.45),
                      ),
                      TweenAnimationBuilder<double>(
                        tween: Tween(
                          end: safeStage / (labels.length - 1),
                        ),
                        duration: duration,
                        curve: Curves.easeOutCubic,
                        builder: (context, value, _) {
                          return FractionallySizedBox(
                            widthFactor:
                                value.clamp(0.0, 1.0).toDouble(),
                            child: Container(
                              color: AppColors.navyDeep,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),

              Row(
                children: [
                  for (var i = 0; i < labels.length; i++)
                    SizedBox(
                      width: slot,
                      child: Column(
                        children: [
                          _Dot(
                            filled: i <= safeStage,
                            current: i == safeStage,
                          ),
                          const SizedBox(height: 8),
                          AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 240),
                            style: AppText.subtitle.copyWith(
                              fontSize: 9,
                              fontWeight: i == safeStage
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: i <= safeStage
                                  ? AppColors.textPrimary
                                  : AppColors.textMuted,
                            ),
                            child: Text(
                              labels[i],
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.clip,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({
    required this.filled,
    required this.current,
  });

  final bool filled;
  final bool current;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      width: current ? 16 : 14,
      height: current ? 16 : 14,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? AppColors.navyDeep : AppColors.card,
        border: Border.all(
          color: filled
              ? AppColors.navyDeep
              : AppColors.navyDeep.withValues(alpha: 0.75),
          width: 2,
        ),
      ),
    );
  }
}