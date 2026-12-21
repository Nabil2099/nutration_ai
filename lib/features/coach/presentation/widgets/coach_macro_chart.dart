import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/data/models/meal_entry.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/day_key.dart';

class CoachMacroChart extends StatelessWidget {
  const CoachMacroChart({
    super.key,
    required this.meals,
    required this.carbsGoalG,
    this.today,
  });

  final List<MealEntry> meals;
  final double carbsGoalG;
  final DateTime? today;

  @override
  Widget build(BuildContext context) {
    final now = today ?? DateTime.now();
    final days = List.generate(7, (i) => calendarDay(now, i - 6));

    double maxStack = 1;
    var loggedDays = 0;
    double totalP = 0, totalC = 0, totalF = 0;

    final stacks = days.map((date) {
      final k = dayKey(date);
      final dayMeals = meals.where((m) => m.localDayKey == k);
      final p = dayMeals.fold<double>(0, (s, m) => s + m.proteinG);
      final c = dayMeals.fold<double>(0, (s, m) => s + m.carbsG);
      final f = dayMeals.fold<double>(0, (s, m) => s + m.fatG);
      if (p + c + f > 0) {
        loggedDays++;
        totalP += p;
        totalC += c;
        totalF += f;
      }
      maxStack = math.max(maxStack, p + c + f);
      return (date: date, p: p, c: c, f: f);
    }).toList();

    final hasMeals = loggedDays > 0;
    final avgText = hasMeals
        ? 'Avg/day: P ${(totalP / loggedDays).round()}g · '
              'C ${(totalC / loggedDays).round()}g · '
              'F ${(totalF / loggedDays).round()}g'
        : 'Log meals to see your macro balance';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardTint,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: const [
              Text(
                '7-Day Macro Distribution',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _LegendDot(color: AppColors.carbs, label: 'C'),
                  SizedBox(width: 8),
                  _LegendDot(color: AppColors.protein, label: 'P'),
                  SizedBox(width: 8),
                  _LegendDot(color: AppColors.fats, label: 'F'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            avgText,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 86,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < stacks.length; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: _StackedBar(
                                protein: hasMeals ? stacks[i].p : 0,
                                carbs: hasMeals ? stacks[i].c : 0,
                                fat: hasMeals ? stacks[i].f : 0,
                                maxTotal: maxStack,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            DateFormat('E')
                                .format(stacks[i].date)
                                .substring(0, 1),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: i == stacks.length - 1
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: i == stacks.length - 1
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StackedBar extends StatelessWidget {
  const _StackedBar({
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.maxTotal,
  });

  final double protein;
  final double carbs;
  final double fat;
  final double maxTotal;

  @override
  Widget build(BuildContext context) {
    final total = protein + carbs + fat;
    if (total <= 0) {
      return Container(
        height: 6,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.border,
          borderRadius: BorderRadius.circular(4),
        ),
      );
    }
    final heightFraction = (total / maxTotal).clamp(0.24, 1.0);
    final totalHeight = 62 * heightFraction;

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        _segment(carbs / total * totalHeight, AppColors.carbs),
        const SizedBox(height: 2),
        _segment(protein / total * totalHeight, AppColors.protein),
        const SizedBox(height: 2),
        _segment(fat / total * totalHeight, AppColors.fats),
      ],
    );
  }

  Widget _segment(double h, Color color) => Container(
    height: math.max(3, h - 2),
    width: double.infinity,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(4),
    ),
  );
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 3),
      Text(
        label,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      ),
    ],
  );
}
