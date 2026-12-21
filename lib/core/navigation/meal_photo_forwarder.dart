import 'package:flutter/foundation.dart';

import '../../features/meals/data/models/meal_photo_estimate.dart';

/// Session-scoped handoff used only when the user explicitly opts to forward
/// a meal photo from `AddMealScreen` to the AI Coach tab.
class MealPhotoForwarder {
  final ValueNotifier<MealPhotoEstimate?> pending =
      ValueNotifier<MealPhotoEstimate?>(null);

  VoidCallback? onOpenCoach;

  void forward(MealPhotoEstimate estimate) {
    pending.value = estimate;
    onOpenCoach?.call();
  }

  MealPhotoEstimate? takePending() {
    final value = pending.value;
    if (value != null) {
      pending.value = null;
    }
    return value;
  }

  void dispose() {
    pending.dispose();
  }
}
