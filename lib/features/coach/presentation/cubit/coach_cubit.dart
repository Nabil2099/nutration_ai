import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/models/meal_entry.dart';
import '../../../../core/data/models/user_profile.dart';
import '../../../../core/data/services/meal_reader.dart';
import '../../../../core/utils/day_key.dart';
import '../../../meals/presentation/cubit/add_meal_cubit.dart' show MealSaver;
import '../../data/models/coach_message.dart';
import '../../data/services/ai_coach_service.dart';
import '../../data/services/coach_guardrails.dart';
import 'coach_state.dart';

class CoachCubit extends Cubit<CoachState> {
  CoachCubit({
    required this.service,
    UserProfile? profile,
    this.mealReader,
    this.onSaveMeal,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(
         CoachState(
           profile: profile,
           messages: [_welcomeMessage(profile, (clock ?? DateTime.now)())],
         ),
       );

  final AiCoachService service;
  final MealPeriodReader? mealReader;
  final MealSaver? onSaveMeal;
  final DateTime Function() _clock;
  StreamSubscription<List<MealEntry>>? _mealSub;

  static CoachMessage _welcomeMessage(UserProfile? profile, DateTime now) {
    final name = profile?.name ?? 'there';
    final goal = profile?.dailyGoals.calories.round() ?? 2000;
    final carbs = profile?.dailyGoals.carbsG.round() ?? 220;
    final protein = profile?.dailyGoals.proteinG.round() ?? 120;
    return CoachMessage(
      id: 'welcome',
      role: CoachRole.assistant,
      badge: 'Macro Analysis',
      timestamp: now,
      showMacroChart: true,
      text:
          'Hi **$name**! I’m synced with your **$goal kcal** daily target '
          '(**${protein}g protein** · **${carbs}g carbs**). '
          'Ask me about your meals, macros, or snap a photo to estimate calories.',
    );
  }

  /// Clears conversation history back to the initial welcome summary.
  void resetChat() {
    if (state.sending) return;
    emit(
      state.copyWith(
        messages: [_welcomeMessage(state.profile, _clock())],
        clearError: true,
      ),
    );
  }

  void start(String uid) {
    _mealSub?.cancel();
    if (mealReader == null || uid.isEmpty) return;
    final today = _clock();
    _mealSub = mealReader!(uid, dayKey(calendarDay(today, -6)), dayKey(today))
        .listen(
          (meals) {
            if (!isClosed) emit(state.copyWith(meals: meals));
          },
          onError: (_) {
            // Keep chat usable even if meal stream fails temporarily.
          },
        );
  }

  Future<void> ask(
    String rawText, {
    Uint8List? imageBytes,
    String? imageMimeType,
    CoachMealLogSuggestion? fallbackMeal,
  }) async {
    final text = rawText.trim();
    if (text.isEmpty || state.sending) return;

    final now = _clock();
    final userMsg = CoachMessage(
      id: 'u_${now.microsecondsSinceEpoch}',
      role: CoachRole.user,
      text: text,
      timestamp: now,
      imageBytes: imageBytes,
      imageMimeType: imageMimeType,
    );

    // Run client-side safety & scope guardrails before calling Gemini.
    final guardrail = CoachGuardrails.check(text);
    if (guardrail.blocked) {
      final safeMsg = CoachMessage(
        id: 'g_${now.microsecondsSinceEpoch}',
        role: CoachRole.assistant,
        badge: guardrail.badge ?? 'Safety Guardrail',
        text: guardrail.safeReply!,
        timestamp: _clock(),
      );
      emit(
        state.copyWith(
          messages: [...state.messages, userMsg, safeMsg],
          sending: false,
          clearError: true,
        ),
      );
      return;
    }

    final historyBeforePrompt = List<CoachMessage>.from(state.messages);
    emit(
      state.copyWith(
        messages: [...state.messages, userMsg],
        sending: true,
        clearError: true,
      ),
    );

    try {
      final reply = await service.sendMessage(
        history: historyBeforePrompt,
        prompt: text,
        profile: state.profile,
        meals: state.meals,
        now: _clock(),
        imageBytes: imageBytes,
        imageMimeType: imageMimeType,
      );
      if (isClosed) return;
      final parsed = AiCoachService.extractMealSuggestion(
        reply,
        fallbackMealType: fallbackMeal?.mealType,
      );
      final aiMsg = CoachMessage(
        id: 'a_${_clock().microsecondsSinceEpoch}',
        role: CoachRole.assistant,
        badge: 'Gemini 3.5 Flash Lite',
        text: parsed.text.isEmpty ? reply : parsed.text,
        timestamp: _clock(),
        suggestedMeal: parsed.suggestedMeal ?? fallbackMeal,
      );
      emit(
        state.copyWith(messages: [...state.messages, aiMsg], sending: false),
      );
    } on AiCoachException catch (e) {
      if (isClosed) return;
      emit(state.copyWith(sending: false, errorMessage: e.message));
    } catch (_) {
      if (isClosed) return;
      emit(
        state.copyWith(
          sending: false,
          errorMessage: 'Could not get a response from AI Coach.',
        ),
      );
    }
  }

  /// Logs the [CoachMealLogSuggestion] attached to [messageId] directly to
  /// the user's meal log. Returns `true` on success.
  Future<bool> logSuggestedMeal(String messageId) async {
    final index = state.messages.indexWhere((m) => m.id == messageId);
    if (index == -1) return false;
    final message = state.messages[index];
    final meal = message.suggestedMeal;
    if (meal == null || message.mealLogged || message.loggingMeal) return false;
    final saver = onSaveMeal;
    if (saver == null) {
      emit(
        state.copyWith(
          errorMessage: 'Meal saving is not connected in this view.',
        ),
      );
      return false;
    }

    _replaceMessage(index, message.copyWith(loggingMeal: true));
    try {
      await saver(
        name: meal.name,
        mealType: meal.mealType,
        servingGrams: meal.servingGrams,
        caloriesKcal: meal.caloriesKcal,
        proteinG: meal.proteinG,
        carbsG: meal.carbsG,
        fatG: meal.fatG,
      );
      if (isClosed) return true;
      final currentIndex = state.messages.indexWhere((m) => m.id == messageId);
      if (currentIndex != -1) {
        _replaceMessage(
          currentIndex,
          state.messages[currentIndex].copyWith(
            loggingMeal: false,
            mealLogged: true,
          ),
        );
      }
      return true;
    } catch (_) {
      if (!isClosed) {
        final currentIndex = state.messages.indexWhere(
          (m) => m.id == messageId,
        );
        if (currentIndex != -1) {
          _replaceMessage(
            currentIndex,
            state.messages[currentIndex].copyWith(loggingMeal: false),
          );
        }
        emit(
          state.copyWith(
            errorMessage: 'Could not add meal to your log. Check your connection and retry.',
          ),
        );
      }
      return false;
    }
  }

  void _replaceMessage(int index, CoachMessage updated) {
    final copy = List<CoachMessage>.from(state.messages);
    copy[index] = updated;
    emit(state.copyWith(messages: copy));
  }

  void clearError() {
    if (state.errorMessage != null) {
      emit(state.copyWith(clearError: true));
    }
  }

  @override
  Future<void> close() async {
    await _mealSub?.cancel();
    return super.close();
  }
}
