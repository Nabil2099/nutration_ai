import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/services/water_tracker_service.dart';

class WaterIntakeCard extends StatelessWidget {
  const WaterIntakeCard({
    super.key,
    required this.cups,
    required this.targetCups,
    required this.onIncrement,
    required this.onDecrement,
  });

  final int cups;
  final int targetCups;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    final liters = (cups * WaterTrackerService.mlPerCup / 1000).toStringAsFixed(
      2,
    );
    final targetLiters = (targetCups * WaterTrackerService.mlPerCup / 1000)
        .toStringAsFixed(1);
    final ratio = targetCups <= 0 ? 0.0 : (cups / targetCups).clamp(0.0, 1.0);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    const waterColor = Color(0xFF4A9BD1);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE5F2FA),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.water_drop_rounded,
                    size: 20,
                    color: waterColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Hydration',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '$cups / $targetCups glasses · ${liters}L of ${targetLiters}L',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.outlined(
                  onPressed: cups <= 0
                      ? null
                      : () {
                          HapticFeedback.lightImpact();
                          onDecrement();
                        },
                  tooltip: 'Remove water glass',
                  style: IconButton.styleFrom(
                    side: const BorderSide(color: AppColors.border),
                    minimumSize: const Size(36, 36),
                    maximumSize: const Size(36, 36),
                  ),
                  icon: const Icon(Icons.remove_rounded, size: 18),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    onIncrement();
                  },
                  tooltip: 'Add water glass',
                  style: IconButton.styleFrom(
                    backgroundColor: waterColor,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(36, 36),
                    maximumSize: const Size(36, 36),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TweenAnimationBuilder<double>(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              tween: Tween<double>(end: ratio),
              builder: (_, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 10,
                borderRadius: BorderRadius.circular(12),
                color: waterColor,
                backgroundColor: const Color(0xFFEAF3F8),
                semanticsLabel: 'Water intake: $cups of $targetCups glasses',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
