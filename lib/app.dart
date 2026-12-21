import 'package:device_preview/device_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app/app_gate.dart';
import 'app/cubit/app_cubit.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/responsive.dart';
import 'core/data/models/meal_entry.dart';
import 'core/data/services/user_profile_service.dart';
import 'core/data/services/meal_reader.dart';
import 'core/navigation/main_shell.dart';
import 'features/auth/data/services/auth_service.dart';
import 'features/home/data/services/water_tracker_service.dart';
import 'features/onboarding/data/services/onboarding_service.dart';

class App extends StatelessWidget {
  const App({
    super.key,
    required this.auth,
    required this.profiles,
    required this.onboarding,
    this.mealReader,
    this.waterTracker,
    this.onDeleteMeal,
    this.onRestoreMeal,
    this.screens = const TeamScreens(),
  });
  final AuthService auth;
  final UserProfileService profiles;
  final OnboardingService onboarding;
  final MealPeriodReader? mealReader;
  final WaterTrackerService? waterTracker;
  final Future<void> Function(String uid, String mealId)? onDeleteMeal;
  final Future<void> Function(String uid, MealEntry meal)? onRestoreMeal;
  final TeamScreens screens;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => AppCubit(auth, onboarding, profiles),
    child: MaterialApp(
      title: 'Nutrition & AI Coach',
      debugShowCheckedModeBanner: false,
      locale: DevicePreview.locale(context),
      builder: (context, child) => DevicePreview.appBuilder(
        context,
        withScreenUtil(child: child ?? const SizedBox.shrink()),
      ),
      theme: AppTheme.light,
      home: AppGate(
        auth: auth,
        profiles: profiles,
        mealReader: mealReader,
        waterTracker: waterTracker,
        onDeleteMeal: onDeleteMeal,
        onRestoreMeal: onRestoreMeal,
        screens: screens,
      ),
    ),
  );
}
