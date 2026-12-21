import 'dart:typed_data';

/// Estimated nutrition breakdown produced from a meal photo.
///
/// Visual calorie estimates are approximate and may not be 100% accurate.
class MealPhotoEstimate {
  const MealPhotoEstimate({
    required this.imageBytes,
    required this.mimeType,
    required this.mealName,
    required this.servingGrams,
    required this.caloriesKcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.notes = '',
    this.mealType,
  });

  final Uint8List imageBytes;
  final String mimeType;
  final String mealName;
  final double servingGrams;
  final double caloriesKcal;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final String notes;
  final String? mealType;

  MealPhotoEstimate copyWith({String? mealType}) => MealPhotoEstimate(
    imageBytes: imageBytes,
    mimeType: mimeType,
    mealName: mealName,
    servingGrams: servingGrams,
    caloriesKcal: caloriesKcal,
    proteinG: proteinG,
    carbsG: carbsG,
    fatG: fatG,
    notes: notes,
    mealType: mealType ?? this.mealType,
  );
}
