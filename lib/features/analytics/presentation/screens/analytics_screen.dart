import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/models/meal_entry.dart';
import '../../../../core/data/models/nutrition_goals.dart';
import '../../../../core/data/services/meal_reader.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../home/presentation/cubit/home_cubit.dart';
import '../../../meals/presentation/cubit/add_meal_cubit.dart' show MealSaver;
import '../../data/services/analytics_service.dart';
import '../cubit/analytics_cubit.dart';
import '../cubit/analytics_state.dart';
import '../widgets/calorie_intake_chart.dart';
import '../widgets/date_strip.dart';
import '../widgets/macro_distribution_card.dart';
import '../widgets/meal_history_card.dart';
import '../widgets/today_nutrition_card.dart';
import '../widgets/weekly_balance_card.dart';
import '../widgets/weekly_insight_card.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({
    super.key,
    this.mealReader,
    this.uid,
    this.onDeleteMeal,
    this.onRestoreMeal,
    this.onOpenCoach,
  });

  final MealPeriodReader? mealReader;
  final String? uid;
  final Future<void> Function(String mealId)? onDeleteMeal;
  final MealSaver? onRestoreMeal;
  final VoidCallback? onOpenCoach;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AnalyticsCubit(mealReader)..start(uid ?? ''),
      child: _AnalyticsBody(
        onDeleteMeal: onDeleteMeal,
        onRestoreMeal: onRestoreMeal,
        onOpenCoach: onOpenCoach,
      ),
    );
  }
}

class _AnalyticsBody extends StatefulWidget {
  const _AnalyticsBody({
    this.onDeleteMeal,
    this.onRestoreMeal,
    this.onOpenCoach,
  });

  final Future<void> Function(String mealId)? onDeleteMeal;
  final MealSaver? onRestoreMeal;
  final VoidCallback? onOpenCoach;

  @override
  State<_AnalyticsBody> createState() => _AnalyticsBodyState();
}

class _AnalyticsBodyState extends State<_AnalyticsBody> {
  bool _showMealHistory = false;

  NutritionGoals _resolveGoals(BuildContext context) {
    try {
      return context.watch<HomeCubit>().state.profile?.dailyGoals ??
          NutritionGoals.defaults;
    } catch (_) {
      return NutritionGoals.defaults;
    }
  }

  Future<void> _deleteWithUndo(BuildContext context, MealEntry meal) async {
    final delete = widget.onDeleteMeal;
    if (delete == null) return;
    await delete(meal.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted ${meal.name}'),
          action: widget.onRestoreMeal == null
              ? null
              : SnackBarAction(
                  label: 'Undo',
                  onPressed: () => widget.onRestoreMeal!(
                    name: meal.name,
                    mealType: meal.mealType,
                    servingGrams: meal.servingGrams,
                    caloriesKcal: meal.caloriesKcal,
                    proteinG: meal.proteinG,
                    carbsG: meal.carbsG,
                    fatG: meal.fatG,
                  ),
                ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final goals = _resolveGoals(context);
    return BlocBuilder<AnalyticsCubit, AnalyticsState>(
      builder: (context, state) {
        return switch (state) {
          AnalyticsLoaded loaded => _loadedView(context, loaded, goals),
          AnalyticsError(:final message) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(message, textAlign: TextAlign.center),
            ),
          ),
          _ => const Center(child: CircularProgressIndicator()),
        };
      },
    );
  }

  Widget _loadedView(
    BuildContext context,
    AnalyticsLoaded state,
    NutritionGoals goals,
  ) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        children: [
          _TabSwitch(
            showMealHistory: _showMealHistory,
            onChanged: (value) => setState(() => _showMealHistory = value),
          ),
          const SizedBox(height: 16),
          if (_showMealHistory)
            ..._mealHistory(context, state, goals)
          else
            ..._trends(state, goals),
        ],
      ),
    );
  }

  List<Widget> _trends(AnalyticsLoaded state, NutritionGoals goals) => [
    WeeklyBalanceCard(weeklyAverage: state.weeklyAverage),
    const SizedBox(height: 16),
    CalorieIntakeChart(
      caloriesByDay: state.caloriesByDay,
      today: DateTime.now(),
    ),
    const SizedBox(height: 16),
    MacroDistributionCard(macros: state.macros),
    const SizedBox(height: 16),
    WeeklyInsightCard(
      message: const AnalyticsService().buildWeeklyInsight(state.meals, goals),
      onTap: widget.onOpenCoach,
    ),
  ];

  List<Widget> _mealHistory(
    BuildContext context,
    AnalyticsLoaded state,
    NutritionGoals goals,
  ) {
    final consumed = state.selectedDayMeals.fold<double>(
      0,
      (sum, meal) => sum + meal.caloriesKcal,
    );
    return [
      DateStrip(
        today: DateTime.now(),
        selectedDay: state.selectedDay,
        onSelected: (day) => context.read<AnalyticsCubit>().selectDay(day),
      ),
      const SizedBox(height: 16),
      TodayNutritionCard(consumedKcal: consumed, goalKcal: goals.calories),
      const SizedBox(height: 16),
      if (state.selectedDayMeals.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Text(
            'No meals logged for this day.',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.textSecondary),
          ),
        )
      else
        for (final meal in state.selectedDayMeals) ...[
          MealHistoryCard(
            meal: meal,
            onDelete: widget.onDeleteMeal == null
                ? null
                : () => _deleteWithUndo(context, meal),
          ),
          const SizedBox(height: 12),
        ],
    ];
  }
}

class _TabSwitch extends StatelessWidget {
  const _TabSwitch({required this.showMealHistory, required this.onChanged});

  final bool showMealHistory;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _TabButton(
            label: 'Nutrition Trends',
            selected: !showMealHistory,
            onTap: () => onChanged(false),
          ),
          _TabButton(
            label: 'Meal History',
            selected: showMealHistory,
            onTap: () => onChanged(true),
          ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: selected ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
