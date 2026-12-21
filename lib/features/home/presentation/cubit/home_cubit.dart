import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/models/meal_entry.dart';
import '../../../../core/data/models/user_profile.dart';
import '../../../../core/data/services/meal_reader.dart';
import '../../../../core/data/services/user_profile_service.dart';
import '../../../../core/utils/day_key.dart';
import '../../../meals/presentation/cubit/add_meal_cubit.dart' show MealSaver;
import '../../data/calculators/home_metrics_calculator.dart';
import '../../data/services/water_tracker_service.dart';
import 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  HomeCubit(
    this.profiles,
    this.mealReader, {
    DateTime Function()? clock,
    this.waterTracker,
    this.onDeleteMeal,
    this.onRestoreMeal,
  }) : clock = clock ?? DateTime.now,
       super(const HomeState(HomeStatus.initial));

  final UserProfileService profiles;
  final MealPeriodReader? mealReader;
  final DateTime Function() clock;
  final WaterTrackerService? waterTracker;
  final Future<void> Function(String uid, String mealId)? onDeleteMeal;
  final Future<void> Function(String uid, MealEntry meal)? onRestoreMeal;

  StreamSubscription<UserProfile>? _profileSub;
  StreamSubscription<List<MealEntry>>? _mealSub;
  Timer? _midnight;
  UserProfile? _profile;
  List<MealEntry>? _meals;
  String? _uid;
  int _generation = 0;
  int _waterCups = 0;

  int get _waterTarget => waterTracker?.targetCups ?? 8;

  Future<void> start(String uid, {bool preserveState = false}) async {
    final gen = ++_generation;
    final canPreserve =
        preserveState &&
        _uid == uid &&
        state.profile != null &&
        state.status != HomeStatus.error;
    _uid = uid;
    _waterCups = waterTracker?.getCups(uid, clock()) ?? 0;
    if (!canPreserve) {
      _profile = null;
      _meals = null;
      emit(
        HomeState(
          HomeStatus.loading,
          waterCups: _waterCups,
          waterTargetCups: _waterTarget,
        ),
      );
    }
    _midnight?.cancel();
    await Future.wait([
      if (_profileSub != null) _profileSub!.cancel(),
      if (_mealSub != null) _mealSub!.cancel(),
    ]);
    if (isClosed || gen != _generation) return;
    final today = clock();
    void fail(Object _) {
      _profile = null;
      _meals = null;
      if (!isClosed && gen == _generation) {
        emit(
          HomeState(
            HomeStatus.error,
            message: 'Could not load your daily summary. Check your connection and retry.',
            waterCups: _waterCups,
            waterTargetCups: _waterTarget,
          ),
        );
      }
    }

    _profileSub = profiles.watchProfile(uid).listen((p) {
      if (isClosed || gen != _generation) return;
      _profile = p;
      _recompute();
    }, onError: fail);
    if (mealReader != null) {
      _mealSub = mealReader!(uid, dayKey(calendarDay(today, -6)), dayKey(today))
          .listen((m) {
            if (isClosed || gen != _generation) return;
            _meals = m;
            _recompute();
          }, onError: fail);
    }
    final untilMidnight = calendarDay(today, 1).difference(today);
    _midnight = Timer(untilMidnight, refresh);
  }

  void _recompute() {
    if (_profile == null || isClosed) return;
    if (mealReader == null) {
      emit(
        HomeState(
          HomeStatus.disconnected,
          profile: _profile,
          waterCups: _waterCups,
          waterTargetCups: _waterTarget,
        ),
      );
      return;
    }
    if (_meals != null) {
      emit(
        HomeState(
          HomeStatus.loaded,
          summary: const HomeMetricsCalculator().build(
            _profile!,
            _meals!,
            clock(),
          ),
          profile: _profile,
          waterCups: _waterCups,
          waterTargetCups: _waterTarget,
        ),
      );
    }
  }

  Future<void> addWaterCup() async {
    final uid = _uid;
    if (uid == null) return;
    final tracker = waterTracker;
    if (tracker != null) {
      _waterCups = await tracker.increment(uid, clock());
    } else {
      _waterCups = (_waterCups + 1).clamp(0, 30);
    }
    if (!isClosed) _recompute();
  }

  Future<void> removeWaterCup() async {
    final uid = _uid;
    if (uid == null || _waterCups <= 0) return;
    final tracker = waterTracker;
    if (tracker != null) {
      _waterCups = await tracker.decrement(uid, clock());
    } else {
      _waterCups = (_waterCups - 1).clamp(0, 30);
    }
    if (!isClosed) _recompute();
  }

  Future<bool> deleteMeal(MealEntry meal) async {
    final uid = _uid;
    final deleter = onDeleteMeal;
    if (uid == null || deleter == null) return false;
    try {
      await deleter(uid, meal.id);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> restoreMeal(MealEntry meal) async {
    final uid = _uid;
    final restorer = onRestoreMeal;
    if (uid == null || restorer == null) return;
    await restorer(uid, meal);
  }

  MealSaver? get restoreSaver {
    final uid = _uid;
    final restorer = onRestoreMeal;
    if (uid == null || restorer == null) return null;
    return ({
      required name,
      required mealType,
      required servingGrams,
      required caloriesKcal,
      required proteinG,
      required carbsG,
      required fatG,
    }) => restorer(
      uid,
      MealEntry(
        id: '',
        name: name,
        mealType: mealType,
        consumedAt: clock(),
        localDayKey: dayKey(clock()),
        servingGrams: servingGrams,
        caloriesKcal: caloriesKcal,
        proteinG: proteinG,
        carbsG: carbsG,
        fatG: fatG,
      ),
    );
  }

  Future<void> refresh() async {
    if (_uid != null) {
      await start(_uid!, preserveState: true);
    }
  }

  void onAppResumed() {
    if (state.summary?.selectedDayKey != dayKey(clock())) refresh();
  }

  @override
  Future<void> close() async {
    ++_generation;
    _midnight?.cancel();
    await _profileSub?.cancel();
    await _mealSub?.cancel();
    return super.close();
  }
}
