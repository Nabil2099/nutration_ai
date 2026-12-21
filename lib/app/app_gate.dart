import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/auth/data/services/auth_service.dart';
import '../features/auth/presentation/cubit/auth_cubit.dart';
import '../features/auth/presentation/cubit/auth_state.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/sign_up_screen.dart';
import '../features/splash/presentation/screens/splash_screen.dart';
import '../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../features/home/data/services/water_tracker_service.dart';
import '../features/home/presentation/cubit/home_cubit.dart';
import '../features/profile/presentation/screens/profile_screen.dart';
import '../core/data/models/meal_entry.dart';
import '../core/data/services/user_profile_service.dart';
import '../core/data/services/meal_reader.dart';
import '../core/navigation/main_shell.dart';
import '../core/navigation/meal_photo_forwarder.dart';
import '../core/widgets/app_error_view.dart';
import 'cubit/app_cubit.dart';
import 'cubit/app_state.dart';

class AppGate extends StatelessWidget {
  const AppGate({
    super.key,
    required this.auth,
    required this.profiles,
    this.mealReader,
    this.waterTracker,
    this.onDeleteMeal,
    this.onRestoreMeal,
    this.screens = const TeamScreens(),
  });
  final AuthService auth;
  final UserProfileService profiles;
  final MealPeriodReader? mealReader;
  final WaterTrackerService? waterTracker;
  final Future<void> Function(String uid, String mealId)? onDeleteMeal;
  final Future<void> Function(String uid, MealEntry meal)? onRestoreMeal;
  final TeamScreens screens;
  @override
  Widget build(BuildContext context) => BlocBuilder<AppCubit, AppState>(
    builder: (context, state) {
      final cubit = context.read<AppCubit>();
      switch (state.status) {
        case AppStatus.checking:
        case AppStatus.preparingUser:
          return const SplashScreen(animateEntrance: false);
        case AppStatus.needsOnboarding:
          return OnboardingScreen(onComplete: cubit.completeOnboarding);
        case AppStatus.unauthenticated:
          return BlocProvider(
            create: (_) => AuthCubit(auth),
            child: const _AuthFlow(),
          );
        case AppStatus.failure:
          return Scaffold(
            body: AppErrorView(
              message: state.message!,
              onRetry: cubit.retry,
              onSignOut: auth.currentUser == null ? null : cubit.signOut,
            ),
          );
        case AppStatus.authenticated:
          final sessionScreens = screens.withProfileFallback(
            (_) => ProfileScreen(
              profile: state.profile!,
              profiles: profiles,
              onLogOut: cubit.signOut,
            ),
          );
          // A session-scoped navigator disposes all pushed pages on logout/UID change.
          return MultiRepositoryProvider(
            key: ValueKey(state.profile!.uid),
            providers: [
              RepositoryProvider<MealPhotoForwarder>(
                create: (_) => MealPhotoForwarder(),
                dispose: (forwarder) => forwarder.dispose(),
              ),
            ],
            child: BlocProvider(
              create: (_) => HomeCubit(
                profiles,
                mealReader,
                waterTracker: waterTracker,
                onDeleteMeal: onDeleteMeal,
                onRestoreMeal: onRestoreMeal,
              )..start(state.profile!.uid),
              child: _SessionNavigator(screens: sessionScreens),
            ),
          );
      }
    },
  );
}

class _AuthFlow extends StatefulWidget {
  const _AuthFlow();
  @override
  State<_AuthFlow> createState() => _AuthFlowState();
}

class _AuthFlowState extends State<_AuthFlow> {
  bool _register = false;
  void _switch() {
    context.read<AuthCubit>().clearError();
    setState(() => _register = !_register);
  }

  @override
  Widget build(BuildContext context) {
    final submitting = context.select<AuthCubit, bool>(
      (cubit) => cubit.state.status == AuthStatus.submitting,
    );
    return PopScope(
      canPop: !_register && !submitting,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _register && !submitting) {
          _switch();
        }
      },
      child: _register
          ? SignUpScreen(
              key: const ValueKey('signup_screen'),
              onSwitch: _switch,
            )
          : LoginScreen(key: const ValueKey('login_screen'), onSwitch: _switch),
    );
  }
}

class _SessionNavigator extends StatefulWidget {
  const _SessionNavigator({required this.screens});
  final TeamScreens screens;
  @override
  State<_SessionNavigator> createState() => _SessionNavigatorState();
}

class _SessionNavigatorState extends State<_SessionNavigator> {
  final _navigator = GlobalKey<NavigatorState>();
  @override
  Widget build(BuildContext context) => NavigatorPopHandler<void>(
    onPopWithResult: (_) => _navigator.currentState!.pop(),
    child: Navigator(
      key: _navigator,
      onGenerateRoute: (_) => MaterialPageRoute<void>(
        builder: (_) => MainShell(screens: widget.screens),
      ),
    ),
  );
}
