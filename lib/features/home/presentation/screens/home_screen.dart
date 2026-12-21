import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/models/meal_entry.dart';
import '../../../../core/theme/responsive.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../cubit/home_cubit.dart';
import '../cubit/home_state.dart';
import '../widgets/calorie_budget_card.dart';
import '../widgets/coach_teaser_card.dart';
import '../widgets/daily_calories_chart.dart';
import '../widgets/greeting_header.dart';
import '../widgets/macro_progress_card.dart';
import '../widgets/today_meals_card.dart';
import '../widgets/water_intake_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onLog,
    required this.onProfile,
    required this.onCoach,
  });

  final VoidCallback onLog;
  final VoidCallback onProfile;
  final VoidCallback onCoach;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<HomeCubit>().onAppResumed();
    }
  }

  Future<void> _deleteWithUndo(
    BuildContext context,
    HomeCubit cubit,
    MealEntry meal,
  ) async {
    final deleted = await cubit.deleteMeal(meal);
    if (!deleted || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted ${meal.name}'),
          action: cubit.onRestoreMeal == null
              ? null
              : SnackBarAction(
                  label: 'Undo',
                  onPressed: () => cubit.restoreMeal(meal),
                ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<HomeCubit, HomeState>(
    builder: (context, state) {
      if (state.status == HomeStatus.loading ||
          state.status == HomeStatus.initial) {
        return const Center(child: CircularProgressIndicator());
      }
      if (state.status == HomeStatus.error) {
        return AppErrorView(
          message: state.message!,
          onRetry: () => context.read<HomeCubit>().refresh(),
        );
      }

      final cubit = context.read<HomeCubit>();
      final summary = state.summary;
      final header = GreetingHeader(
        name: state.profile!.name,
        date: cubit.clock(),
        onProfile: widget.onProfile,
        streakDays: summary?.streakDays ?? 0,
        statusLabel: summary?.statusLabel ?? 'Ready to Log',
      );
      final waterCard = WaterIntakeCard(
        cups: state.waterCups,
        targetCups: state.waterTargetCups,
        onIncrement: cubit.addWaterCup,
        onDecrement: cubit.removeWaterCup,
      );

      return RefreshIndicator(
        onRefresh: cubit.refresh,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              20.rw,
              20.rw,
              20.rw,
              20.rw + MediaQuery.paddingOf(context).bottom,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    header,
                    const SizedBox(height: 24),
                    if (summary == null) ...[
                      _DisconnectedMealCard(
                        dailyCaloriesGoal: state.profile!.dailyGoals.calories,
                        onLog: widget.onLog,
                      ),
                      const SizedBox(height: 20),
                      waterCard,
                      const SizedBox(height: 20),
                      CoachTeaserCard(onTap: widget.onCoach),
                    ] else if (constraints.maxWidth >= 720)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                CalorieBudgetCard(
                                  summary: summary,
                                  onLog: widget.onLog,
                                  onEditGoal: widget.onProfile,
                                ),
                                const SizedBox(height: 20),
                                waterCard,
                                const SizedBox(height: 20),
                                CoachTeaserCard(
                                  onTap: widget.onCoach,
                                  summary: summary,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Column(
                              children: [
                                DailyCaloriesChart(
                                  days: summary.sevenDayTotals,
                                  goal: summary.goalCalories,
                                ),
                                const SizedBox(height: 20),
                                MacroProgressCard(summary: summary),
                                const SizedBox(height: 20),
                                TodayMealsCard(
                                  meals: summary.todayMeals,
                                  onLog: widget.onLog,
                                  onDelete: cubit.onDeleteMeal == null
                                      ? null
                                      : (meal) => _deleteWithUndo(
                                          context,
                                          cubit,
                                          meal,
                                        ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    else ...[
                      CalorieBudgetCard(
                        summary: summary,
                        onLog: widget.onLog,
                        onEditGoal: widget.onProfile,
                      ),
                      const SizedBox(height: 20),
                      waterCard,
                      const SizedBox(height: 20),
                      DailyCaloriesChart(
                        days: summary.sevenDayTotals,
                        goal: summary.goalCalories,
                      ),
                      const SizedBox(height: 20),
                      MacroProgressCard(summary: summary),
                      const SizedBox(height: 20),
                      TodayMealsCard(
                        meals: summary.todayMeals,
                        onLog: widget.onLog,
                        onDelete: cubit.onDeleteMeal == null
                            ? null
                            : (meal) => _deleteWithUndo(context, cubit, meal),
                      ),
                      const SizedBox(height: 20),
                      CoachTeaserCard(onTap: widget.onCoach, summary: summary),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _DisconnectedMealCard extends StatelessWidget {
  const _DisconnectedMealCard({
    required this.dailyCaloriesGoal,
    required this.onLog,
  });

  final double dailyCaloriesGoal;
  final VoidCallback onLog;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.link_off_outlined, size: 48),
          const SizedBox(height: 16),
          Text(
            'No meal data connected',
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          const Text(
            'The Meals service has not been integrated yet. Your saved goals are available; calorie and macro totals will appear once the team connects meal data.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          Text(
            'Daily calorie goal: ${dailyCaloriesGoal.round()} kcal',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onLog,
            icon: const Icon(Icons.add),
            label: const Text('Quick Log Meal'),
          ),
        ],
      ),
    ),
  );
}
