import 'package:flutter/material.dart';

import '../../../../core/data/models/meal_entry.dart';
import '../../../../core/theme/app_colors.dart';

/// Horizontal quick re-log strip showing the user's own recently logged meals.
class RecentMealsStrip extends StatelessWidget {
  const RecentMealsStrip({
    super.key,
    required this.meals,
    required this.onRelog,
  });

  final List<MealEntry> meals;
  final ValueChanged<MealEntry> onRelog;

  @override
  Widget build(BuildContext context) {
    if (meals.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'Quick re-log',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 58,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: meals.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, index) {
              final meal = meals[index];
              return ActionChip(
                avatar: const Icon(
                  Icons.history_rounded,
                  size: 16,
                  color: AppColors.primary,
                ),
                label: Text(
                  '${meal.name} · ${meal.caloriesKcal.round()} kcal',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                backgroundColor: Colors.white,
                side: const BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                onPressed: () => onRelog(meal),
              );
            },
          ),
        ),
      ],
    );
  }
}
