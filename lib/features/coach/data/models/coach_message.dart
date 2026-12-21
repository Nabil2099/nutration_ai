import 'dart:typed_data';

enum CoachRole { user, assistant }

/// Structured meal log suggestion attached to an AI Coach response so the
/// user can log it straight from the chat bubble.
class CoachMealLogSuggestion {
  const CoachMealLogSuggestion({
    required this.name,
    required this.mealType,
    required this.servingGrams,
    required this.caloriesKcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
  });

  final String name;
  final String mealType;
  final double servingGrams;
  final double caloriesKcal;
  final double proteinG;
  final double carbsG;
  final double fatG;
}

class CoachMessage {
  const CoachMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.timestamp,
    this.badge,
    this.showMacroChart = false,
    this.fuelIdeaTitle,
    this.fuelIdeaSubtitle,
    this.imageBytes,
    this.imageMimeType,
    this.suggestedMeal,
    this.mealLogged = false,
    this.loggingMeal = false,
  });

  final String id;
  final CoachRole role;
  final String text;
  final DateTime timestamp;
  final String? badge;
  final bool showMacroChart;
  final String? fuelIdeaTitle;
  final String? fuelIdeaSubtitle;
  final Uint8List? imageBytes;
  final String? imageMimeType;
  final CoachMealLogSuggestion? suggestedMeal;
  final bool mealLogged;
  final bool loggingMeal;

  CoachMessage copyWith({
    CoachMealLogSuggestion? suggestedMeal,
    bool? mealLogged,
    bool? loggingMeal,
  }) => CoachMessage(
    id: id,
    role: role,
    text: text,
    timestamp: timestamp,
    badge: badge,
    showMacroChart: showMacroChart,
    fuelIdeaTitle: fuelIdeaTitle,
    fuelIdeaSubtitle: fuelIdeaSubtitle,
    imageBytes: imageBytes,
    imageMimeType: imageMimeType,
    suggestedMeal: suggestedMeal ?? this.suggestedMeal,
    mealLogged: mealLogged ?? this.mealLogged,
    loggingMeal: loggingMeal ?? this.loggingMeal,
  );
}
