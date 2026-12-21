import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/models/meal_photo_estimate.dart';
import 'meal_info_pill.dart';

class MealPhotoCard extends StatelessWidget {
  const MealPhotoCard({
    super.key,
    required this.analyzing,
    required this.estimate,
    required this.errorMessage,
    required this.onCamera,
    required this.onGallery,
    required this.onUseEstimate,
    required this.onAskCoach,
    required this.onClear,
  });

  final bool analyzing;
  final MealPhotoEstimate? estimate;
  final String? errorMessage;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback onUseEstimate;
  final VoidCallback onAskCoach;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: AppColors.border),
      boxShadow: [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.04),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: analyzing
        ? const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                ),
                SizedBox(width: 12),
                Flexible(
                  child: Text(
                    'Estimating calories from your photo…',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          )
        : estimate != null
        ? _EstimateResult(
            estimate: estimate!,
            onUseEstimate: onUseEstimate,
            onAskCoach: onAskCoach,
            onClear: onClear,
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: AppColors.mintBadge,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.camera_alt_outlined,
                      size: 20,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Snap or upload your meal',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Get an instant calorie estimate from a photo',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (errorMessage != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4E5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFF3D4A5)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 16,
                        color: Color(0xFF9A5B00),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          errorMessage!,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF7A4800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onCamera,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.border),
                        minimumSize: const Size.fromHeight(42),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      icon: const Icon(Icons.photo_camera_outlined, size: 17),
                      label: const Text(
                        'Camera',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onGallery,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryContainer,
                        foregroundColor: AppColors.primary,
                        minimumSize: const Size.fromHeight(42),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      icon: const Icon(Icons.photo_library_outlined, size: 17),
                      label: const Text(
                        'Upload',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
  );
}

class _EstimateResult extends StatelessWidget {
  const _EstimateResult({
    required this.estimate,
    required this.onUseEstimate,
    required this.onAskCoach,
    required this.onClear,
  });

  final MealPhotoEstimate estimate;
  final VoidCallback onUseEstimate;
  final VoidCallback onAskCoach;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.memory(
              estimate.imageBytes,
              width: 64,
              height: 64,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: 64,
                height: 64,
                color: AppColors.surfaceVariant,
                child: const Icon(Icons.image_outlined),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  estimate.mealName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '~${estimate.caloriesKcal.round()} kcal · ${estimate.servingGrams.round()}g',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    MealInfoPill(
                      label: '${estimate.proteinG.round()}g P',
                      backgroundColor: const Color(0xFFF8E8E3),
                      fontSize: 10,
                    ),
                    MealInfoPill(
                      label: '${estimate.carbsG.round()}g C',
                      backgroundColor: const Color(0xFFF8F1DF),
                      fontSize: 10,
                    ),
                    MealInfoPill(
                      label: '${estimate.fatG.toStringAsFixed(1)}g F',
                      backgroundColor: const Color(0xFFE7F1F8),
                      fontSize: 10,
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onClear,
            tooltip: 'Remove photo',
            visualDensity: VisualDensity.compact,
            icon: const Icon(
              Icons.close_rounded,
              size: 18,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
      if (estimate.notes.isNotEmpty) ...[
        const SizedBox(height: 8),
        Text(
          estimate.notes,
          style: const TextStyle(
            fontSize: 11.5,
            color: AppColors.textSecondary,
          ),
        ),
      ],
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8E6),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFF1D79A)),
        ),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline_rounded,
              size: 16,
              color: Color(0xFF9A6700),
            ),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Visual estimate only — calories may not be 100% accurate. '
                'Adjust portions or ask AI Coach for a more accurate breakdown.',
                style: TextStyle(
                  fontSize: 11,
                  height: 1.35,
                  color: Color(0xFF7A5200),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton.icon(
            onPressed: onUseEstimate,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 40),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            icon: const Icon(Icons.add_rounded, size: 17),
            label: const Text(
              'Use Estimate',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          OutlinedButton.icon(
            onPressed: onAskCoach,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              minimumSize: const Size(0, 40),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            icon: const Icon(Icons.auto_awesome, size: 15),
            label: const Text(
              'Ask AI Coach',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    ],
  );
}
