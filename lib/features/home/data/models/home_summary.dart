import '../../../../core/data/models/meal_entry.dart';
import '../../../../core/data/models/nutrition_goals.dart';

class DailyCalories {
  const DailyCalories(this.day, this.calories);
  final DateTime day;
  final double? calories;
}

class HomeSummary {
  HomeSummary({
    required this.userName,
    required this.selectedDayKey,
    required this.goals,
    required this.consumedCalories,
    required this.remainingCalories,
    required this.progressFraction,
    required this.proteinConsumedG,
    required this.carbsConsumedG,
    required this.fatConsumedG,
    required List<DailyCalories> sevenDayTotals,
    this.streakDays = 0,
    this.statusLabel = 'Just Started',
    this.macroStatusLabel = 'No Data',
    List<MealEntry> todayMeals = const [],
    List<MealEntry> recentUniqueMeals = const [],
  }) : sevenDayTotals = List.unmodifiable(sevenDayTotals),
       todayMeals = List.unmodifiable(todayMeals),
       recentUniqueMeals = List.unmodifiable(recentUniqueMeals);

  final String userName;
  final String selectedDayKey;
  final NutritionGoals goals;

  double get goalCalories => goals.calories;
  bool get hasLoggedMealsToday =>
      sevenDayTotals.isNotEmpty && sevenDayTotals.last.calories != null;

  final double consumedCalories;
  final double remainingCalories;
  final double progressFraction;
  final double proteinConsumedG;
  final double carbsConsumedG;
  final double fatConsumedG;
  final List<DailyCalories> sevenDayTotals;
  final int streakDays;
  final String statusLabel;
  final String macroStatusLabel;
  final List<MealEntry> todayMeals;
  final List<MealEntry> recentUniqueMeals;
}
