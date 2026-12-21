import '../../../../core/data/models/meal_entry.dart';
import '../../../../core/data/models/user_profile.dart';
import '../../../../core/utils/day_key.dart';
import '../../../../core/utils/nutrition_math.dart';
import '../models/home_summary.dart';

class HomeMetricsCalculator {
  const HomeMetricsCalculator();

  HomeSummary build(
    UserProfile profile,
    List<MealEntry> meals,
    DateTime today,
  ) {
    final key = dayKey(today);
    final current = meals.where((m) => m.localDayKey == key).toList()
      ..sort((a, b) => a.consumedAt.compareTo(b.consumedAt));
    double sum(Iterable<MealEntry> entries, double Function(MealEntry) value) =>
        entries.fold(0.0, (total, meal) {
          final v = value(meal);
          return total + (v.isFinite && v >= 0 ? v : 0);
        });

    final consumed = sum(current, (m) => m.caloriesKcal);
    final protein = sum(current, (m) => m.proteinG);
    final carbs = sum(current, (m) => m.carbsG);
    final fat = sum(current, (m) => m.fatG);
    final goal = profile.dailyGoals.calories;
    final remaining = goal - consumed;
    final fraction = progress(consumed, goal);

    final loggedKeys = {for (final m in meals) m.localDayKey};
    final streak = _calculateStreak(loggedKeys, today);
    final statusLabel = _pacingStatus(
      hasMealsToday: current.isNotEmpty,
      goal: goal,
      remaining: remaining,
      fraction: fraction,
    );
    final macroStatusLabel = _macroStatus(
      hasMealsToday: current.isNotEmpty,
      protein: protein,
      proteinGoal: profile.dailyGoals.proteinG,
      carbs: carbs,
      carbsGoal: profile.dailyGoals.carbsG,
      fat: fat,
      fatGoal: profile.dailyGoals.fatG,
    );

    final recentUnique = <MealEntry>[];
    final seenNames = <String>{};
    final sortedDesc = List<MealEntry>.from(meals)
      ..sort((a, b) => b.consumedAt.compareTo(a.consumedAt));
    for (final entry in sortedDesc) {
      final norm = entry.name.trim().toLowerCase();
      if (norm.isNotEmpty && seenNames.add(norm)) {
        recentUnique.add(entry);
        if (recentUnique.length >= 6) break;
      }
    }

    return HomeSummary(
      userName: profile.name,
      selectedDayKey: key,
      goals: profile.dailyGoals,
      consumedCalories: consumed,
      remainingCalories: remaining,
      progressFraction: fraction,
      proteinConsumedG: protein,
      carbsConsumedG: carbs,
      fatConsumedG: fat,
      streakDays: streak,
      statusLabel: statusLabel,
      macroStatusLabel: macroStatusLabel,
      todayMeals: current,
      recentUniqueMeals: recentUnique,
      sevenDayTotals: List.generate(7, (i) {
        final date = calendarDay(today, i - 6);
        final entries = meals.where((m) => m.localDayKey == dayKey(date));
        return DailyCalories(
          date,
          entries.isEmpty ? null : sum(entries, (m) => m.caloriesKcal),
        );
      }),
    );
  }

  /// Counts consecutive logged days ending today, or yesterday if the user has
  /// not logged their first meal of today yet.
  int _calculateStreak(Set<String> loggedKeys, DateTime today) {
    if (loggedKeys.isEmpty) return 0;
    var offset = loggedKeys.contains(dayKey(today)) ? 0 : -1;
    var count = 0;
    while (loggedKeys.contains(dayKey(calendarDay(today, offset)))) {
      count++;
      offset--;
    }
    return count;
  }

  String _pacingStatus({
    required bool hasMealsToday,
    required double goal,
    required double remaining,
    required double fraction,
  }) {
    if (goal <= 0) return 'Set Goal';
    if (!hasMealsToday) return 'Ready to Log';
    if (remaining < 0) return 'Over Goal';
    if (fraction >= 0.85) return 'Goal Met';
    return 'On Track';
  }

  String _macroStatus({
    required bool hasMealsToday,
    required double protein,
    required double proteinGoal,
    required double carbs,
    required double carbsGoal,
    required double fat,
    required double fatGoal,
  }) {
    if (!hasMealsToday) return 'No Data';
    final pPct = progress(protein, proteinGoal);
    final cPct = progress(carbs, carbsGoal);
    final fPct = progress(fat, fatGoal);
    if ((proteinGoal > 0 && protein > proteinGoal * 1.15) ||
        (carbsGoal > 0 && carbs > carbsGoal * 1.15) ||
        (fatGoal > 0 && fat > fatGoal * 1.15)) {
      return 'Over Target';
    }
    if (proteinGoal > 0 && pPct + 0.2 < ((cPct + fPct) / 2)) {
      return 'Low Protein';
    }
    return 'Balanced';
  }
}
