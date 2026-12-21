import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../coach/data/services/ai_coach_service.dart';
import '../../data/models/meal_photo_estimate.dart';
import '../../data/models/suggested_food.dart';
import 'add_meal_state.dart';

typedef MealSaver = Future<void> Function({
  required String name,
  required String mealType,
  required double servingGrams,
  required double caloriesKcal,
  required double proteinG,
  required double carbsG,
  required double fatG,
});

typedef MealPhotoAnalyzer = Future<MealPhotoEstimate> Function({
  required Uint8List imageBytes,
  required String mimeType,
  String? mealType,
});

class AddMealCubit extends Cubit<AddMealState> {
  AddMealCubit({this.onSave, this.photoAnalyzer})
    : super(
        AddMealState(
          mealType: 'Lunch',
          query: '',
          portions: {SuggestedFood.suggestions.first.name: 100},
        ),
      );

  final MealSaver? onSave;
  final MealPhotoAnalyzer? photoAnalyzer;

  void selectMealType(String mealType) {
    if (AddMealState.mealTypes.contains(mealType)) {
      emit(_copyWith(mealType: mealType, clearError: true));
    }
  }

  void search(String query) => emit(_copyWith(query: query.trim()));

  void toggleFood(SuggestedFood food) {
    final portions = Map<String, int>.from(state.portions);
    if (portions.containsKey(food.name)) {
      portions.remove(food.name);
    } else {
      portions[food.name] = 100;
    }
    emit(_copyWith(portions: portions, clearError: true));
  }

  void setPortion(SuggestedFood food, int grams) {
    final portions = Map<String, int>.from(state.portions);
    if (grams <= 0) {
      portions.remove(food.name);
    } else {
      portions[food.name] = grams.clamp(0, 2000);
    }
    emit(_copyWith(portions: portions, clearError: true));
  }

  void toggleFilterByMealType() =>
      emit(_copyWith(filterByMealType: !state.filterByMealType));

  /// Adds a user-defined custom food/meal and selects it with [servingGrams].
  void addCustomFood({
    required String name,
    required double servingGrams,
    required double calories,
    required double proteinG,
    required double carbsG,
    required double fatG,
    String emoji = '🍽️',
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || servingGrams <= 0) return;
    final factor = 100 / servingGrams;
    final custom = SuggestedFood(
      name: trimmed,
      subtitle: 'Custom · ${state.mealType}',
      caloriesPer100g: calories * factor,
      proteinPer100g: proteinG * factor,
      carbsPer100g: carbsG * factor,
      fatPer100g: fatG * factor,
      emoji: emoji,
      mealTypes: {state.mealType},
    );
    final updatedCustom = [
      custom,
      ...state.customFoods.where((f) => f.name != trimmed),
    ];
    final portions = Map<String, int>.from(state.portions);
    portions[trimmed] = servingGrams.round().clamp(1, 2000);
    emit(
      _copyWith(
        customFoods: updatedCustom,
        portions: portions,
        clearError: true,
      ),
    );
  }

  void clearPhotoEstimate() =>
      emit(_copyWith(clearPhotoEstimate: true, clearPhotoError: true));

  /// Estimates calories and macros for a captured or uploaded meal photo.
  /// Never forwards the image to AI Coach automatically; the user decides.
  Future<void> analyzePhoto({
    required Uint8List imageBytes,
    required String mimeType,
  }) async {
    if (state.analyzingPhoto || imageBytes.isEmpty) return;
    final analyzer = photoAnalyzer ?? AiCoachService().analyzeMealPhoto;
    emit(
      _copyWith(
        analyzingPhoto: true,
        clearPhotoError: true,
        clearPhotoEstimate: true,
      ),
    );
    try {
      final estimate = await analyzer(
        imageBytes: imageBytes,
        mimeType: mimeType,
        mealType: state.mealType,
      );
      if (isClosed) return;
      emit(_copyWith(analyzingPhoto: false, photoEstimate: estimate));
    } on AiCoachException catch (e) {
      if (isClosed) return;
      emit(_copyWith(analyzingPhoto: false, photoError: e.message));
    } catch (_) {
      if (isClosed) return;
      emit(
        _copyWith(
          analyzingPhoto: false,
          photoError: 'Could not estimate calories from this photo. Try again.',
        ),
      );
    }
  }

  /// Applies the current photo estimate as a selected custom meal so it can be
  /// adjusted and logged.
  bool applyPhotoEstimate() {
    final estimate = state.photoEstimate;
    if (estimate == null) return false;
    addCustomFood(
      name: estimate.mealName,
      servingGrams: estimate.servingGrams,
      calories: estimate.caloriesKcal,
      proteinG: estimate.proteinG,
      carbsG: estimate.carbsG,
      fatG: estimate.fatG,
      emoji: '📸',
    );
    return true;
  }

  /// Persists the selected foods as a single meal entry. Returns `true` if
  /// saved successfully, `false` otherwise.
  Future<bool> submit() async {
    final foods = state.selectedFoods;
    if (foods.isEmpty || state.saving) return false;
    final save = onSave;
    if (save == null) {
      emit(
        _copyWith(
          errorMessage: 'Meal selected. Saving will be enabled when the meal service is connected.',
        ),
      );
      return false;
    }
    emit(_copyWith(saving: true, clearError: true));
    final joinedName = foods.map((f) => f.name).join(' + ');
    final safeName = joinedName.length > 200
        ? joinedName.substring(0, 200)
        : joinedName;
    final totalGrams = foods.fold<double>(
      0,
      (sum, f) => sum + (state.portions[f.name] ?? 0),
    );
    try {
      await save(
        name: safeName,
        mealType: state.mealType.toLowerCase(),
        servingGrams: totalGrams,
        caloriesKcal: state.calories,
        proteinG: state.protein,
        carbsG: state.carbs,
        fatG: state.fat,
      );
      if (!isClosed) emit(_copyWith(saving: false));
      return true;
    } catch (_) {
      if (!isClosed) {
        emit(
          _copyWith(
            saving: false,
            errorMessage:
                'Could not save meal. Check your connection and retry.',
          ),
        );
      }
      return false;
    }
  }

  AddMealState _copyWith({
    String? mealType,
    String? query,
    Map<String, int>? portions,
    List<SuggestedFood>? customFoods,
    bool? filterByMealType,
    bool? saving,
    String? errorMessage,
    bool clearError = false,
    bool? analyzingPhoto,
    MealPhotoEstimate? photoEstimate,
    bool clearPhotoEstimate = false,
    String? photoError,
    bool clearPhotoError = false,
  }) => AddMealState(
    mealType: mealType ?? state.mealType,
    query: query ?? state.query,
    portions: portions ?? state.portions,
    customFoods: customFoods ?? state.customFoods,
    filterByMealType: filterByMealType ?? state.filterByMealType,
    saving: saving ?? state.saving,
    errorMessage: clearError ? null : (errorMessage ?? state.errorMessage),
    analyzingPhoto: analyzingPhoto ?? state.analyzingPhoto,
    photoEstimate: clearPhotoEstimate
        ? null
        : (photoEstimate ?? state.photoEstimate),
    photoError: clearPhotoError ? null : (photoError ?? state.photoError),
  );
}
