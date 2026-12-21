import '../../../../core/data/models/meal_entry.dart';
import '../../../../core/data/models/nutrition_goals.dart';

class MacroAverages {
  const MacroAverages({
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
  });

  final double proteinG;
  final double carbsG;
  final double fatG;

  double get proteinKcal => proteinG * 4;
  double get carbsKcal => carbsG * 4;
  double get fatKcal => fatG * 9;
  double get totalKcal => proteinKcal + carbsKcal + fatKcal;

  double get proteinPercent => totalKcal == 0 ? 0 : proteinKcal / totalKcal;
  double get carbsPercent => totalKcal == 0 ? 0 : carbsKcal / totalKcal;
  double get fatPercent => totalKcal == 0 ? 0 : fatKcal / totalKcal;
}

class AnalyticsService {
  const AnalyticsService();

  Map<String, double> caloriesByDay(List<MealEntry> meals) {
    final totals = <String, double>{};
    for (final meal in meals) {
      totals.update(
        meal.localDayKey,
        (value) => value + meal.caloriesKcal,
        ifAbsent: () => meal.caloriesKcal,
      );
    }
    return totals;
  }

  /// Counts distinct days in the period that have at least one logged meal.
  int loggedDaysCount(List<MealEntry> meals) =>
      meals.map((m) => m.localDayKey).toSet().length;

  /// Average daily calories across **logged days** (consistent with Home Dashboard).
  double weeklyAverageCalories(List<MealEntry> meals) {
    final days = loggedDaysCount(meals);
    if (days == 0) return 0;
    final total = meals.fold<double>(0, (sum, meal) => sum + meal.caloriesKcal);
    return total / days;
  }

  /// Average daily macros across **logged days** (consistent with Home Dashboard).
  MacroAverages macroAverages(List<MealEntry> meals) {
    final days = loggedDaysCount(meals);
    if (days == 0) {
      return const MacroAverages(proteinG: 0, carbsG: 0, fatG: 0);
    }
    var protein = 0.0;
    var carbs = 0.0;
    var fat = 0.0;
    for (final meal in meals) {
      protein += meal.proteinG;
      carbs += meal.carbsG;
      fat += meal.fatG;
    }
    return MacroAverages(
      proteinG: protein / days,
      carbsG: carbs / days,
      fatG: fat / days,
    );
  }

  /// Generates a concise, real data-driven insight from the user's 7-day logs.
  String buildWeeklyInsight(List<MealEntry> meals, NutritionGoals goals) {
    final days = loggedDaysCount(meals);
    if (days == 0) {
      return 'Log your first meal to unlock personalized weekly calorie and macro insights.';
    }
    final avgKcal = weeklyAverageCalories(meals);
    final macros = macroAverages(meals);
    final delta = (avgKcal - goals.calories).round();
    final deltaText = delta.abs() <= 100
        ? 'right on target (${goals.calories.round()} kcal)'
        : delta > 0
        ? '${delta.abs()} kcal above your daily goal'
        : '${delta.abs()} kcal under your daily goal';
    final proteinGap = (goals.proteinG - macros.proteinG).round();
    final proteinTip = proteinGap > 15
        ? ' Try adding ~${proteinGap}g more protein per day to hit your ${goals.proteinG.round()}g target.'
        : ' Your protein intake (${macros.proteinG.round()}g/day) looks strong!';
    return 'You logged $days of the last 7 days, averaging ${avgKcal.round()} kcal/day — $deltaText.$proteinTip';
  }
}
