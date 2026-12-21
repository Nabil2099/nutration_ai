import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:nutration_ai/core/data/models/nutrition_goals.dart';
import 'package:nutration_ai/features/analytics/data/services/analytics_service.dart';
import 'package:nutration_ai/features/home/data/services/water_tracker_service.dart';

import 'metrics_test.dart' show meal;

void main() {
  test('AnalyticsService averages by logged days and builds real insight', () {
    const service = AnalyticsService();
    final meals = [
      meal(1800, key: '2026-11-15'),
      meal(2200, key: '2026-11-14'),
    ];
    expect(service.loggedDaysCount(meals), 2);
    expect(service.weeklyAverageCalories(meals), 2000);
    expect(service.macroAverages(meals).proteinG, 31);

    final insight = service.buildWeeklyInsight(meals, NutritionGoals.defaults);
    expect(insight, contains('2 of the last 7 days'));
    expect(insight, contains('2000 kcal/day'));
    expect(insight, contains('right on target'));
  });

  test('WaterTrackerService stores per-day cups in local Hive', () async {
    final dir = await Directory.systemTemp.createTemp('water_test_');
    Hive.init(dir.path);
    final box = await Hive.openBox<dynamic>('water_prefs');
    final service = WaterTrackerService(box, targetCups: 8);
    final today = DateTime(2026, 12, 22);
    final tomorrow = DateTime(2026, 12, 23);

    expect(service.getCups('u1', today), 0);
    expect(await service.increment('u1', today), 1);
    expect(await service.increment('u1', today), 2);
    expect(service.getCups('u1', tomorrow), 0);
    expect(await service.decrement('u1', today), 1);
    expect(await service.decrement('u1', today), 0);
    expect(await service.decrement('u1', today), 0);

    await box.close();
    await dir.delete(recursive: true);
  });
}
