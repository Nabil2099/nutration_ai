import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutration_ai/core/theme/app_theme.dart';
import 'package:nutration_ai/features/meals/data/models/meal_photo_estimate.dart';
import 'package:nutration_ai/features/meals/presentation/screens/add_meal_screen.dart';
import 'package:nutration_ai/features/meals/presentation/widgets/meal_photo_card.dart';

void main() {
  testWidgets('Add Meal renders and updates meal selection', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const AddMealScreen()),
    );
    await tester.pump();

    expect(find.text('Add Meal'), findsOneWidget);
    expect(find.text('Grilled Chicken Breast'), findsOneWidget);
    expect(find.text('Added to Lunch'), findsOneWidget);

    await tester.tap(find.text('Dinner'));
    await tester.pump();
    expect(find.text('Added to Dinner'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Steamed Broccoli'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byTooltip('Add Steamed Broccoli'));
    await tester.pump();
    expect(find.byTooltip('Remove Steamed Broccoli'), findsOneWidget);
    expect(find.text('257 kcal'), findsOneWidget);
  });

  testWidgets('Breakfast, Snack, and Custom meal creation work', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const AddMealScreen()),
    );
    await tester.pump();

    await tester.tap(find.text('Breakfast'));
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Rolled Oats & Berries'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Rolled Oats & Berries'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Snack'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Snack'));
    await tester.tap(find.text('Snack'));
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Roasted Almonds'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Roasted Almonds'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Custom meal'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Custom meal'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Meal or food name'),
      'Homemade Shakshuka',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Calories (kcal)'),
      '320',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Add Meal'));
    await tester.pumpAndSettle();

    expect(find.text('Homemade Shakshuka'), findsOneWidget);
    expect(find.byTooltip('Remove Homemade Shakshuka'), findsOneWidget);
    // 220 kcal default Grilled Chicken Breast + 320 kcal custom meal = 540 kcal
    expect(find.text('540 kcal'), findsOneWidget);
  });

  testWidgets(
    'MealPhotoCard shows estimate disclaimer and forwards only on opt-in',
    (tester) async {
      var used = false;
      var forwarded = false;
      final estimate = MealPhotoEstimate(
        imageBytes: Uint8List.fromList([1, 2, 3]),
        mimeType: 'image/jpeg',
        mealName: 'Chicken Rice Bowl',
        servingGrams: 300,
        caloriesKcal: 420,
        proteinG: 30,
        carbsG: 48,
        fatG: 11,
        notes: 'Oil amount is estimated.',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: MealPhotoCard(
              analyzing: false,
              estimate: estimate,
              errorMessage: null,
              onCamera: () {},
              onGallery: () {},
              onUseEstimate: () => used = true,
              onAskCoach: () => forwarded = true,
              onClear: () {},
            ),
          ),
        ),
      );

      expect(find.text('Chicken Rice Bowl'), findsOneWidget);
      expect(find.text('~420 kcal · 300g'), findsOneWidget);
      expect(find.textContaining('may not be 100% accurate'), findsOneWidget);
      expect(forwarded, false);

      await tester.tap(find.text('Use Estimate'));
      expect(used, true);
      expect(forwarded, false);

      await tester.tap(find.text('Ask AI Coach'));
      expect(forwarded, true);
    },
  );
}
