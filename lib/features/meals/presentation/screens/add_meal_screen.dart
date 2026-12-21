import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/data/models/meal_entry.dart';
import '../../../../core/navigation/meal_photo_forwarder.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/meal_photo_estimate.dart';
import '../cubit/add_meal_cubit.dart';
import '../cubit/add_meal_state.dart';
import '../widgets/add_meal_header.dart';
import '../widgets/add_meal_summary_bar.dart';
import '../widgets/coach_suggestion_banner.dart';
import '../widgets/custom_food_dialog.dart';
import '../widgets/meal_photo_card.dart';
import '../widgets/meal_search_field.dart';
import '../widgets/meal_type_selector.dart';
import '../widgets/recent_meals_strip.dart';
import '../widgets/suggested_food_card.dart';
import '../widgets/suggested_food_header.dart';

class AddMealScreen extends StatelessWidget {
  const AddMealScreen({
    super.key,
    this.onSave,
    this.photoAnalyzer,
    this.onForwardToCoach,
    this.recentMeals = const [],
    this.onOpenCoach,
  });

  final MealSaver? onSave;
  final MealPhotoAnalyzer? photoAnalyzer;
  final ValueChanged<MealPhotoEstimate>? onForwardToCoach;
  final List<MealEntry> recentMeals;
  final VoidCallback? onOpenCoach;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => AddMealCubit(onSave: onSave, photoAnalyzer: photoAnalyzer),
    child: _AddMealView(
      onForwardToCoach: onForwardToCoach,
      recentMeals: recentMeals,
      onOpenCoach: onOpenCoach,
    ),
  );
}

class _AddMealView extends StatefulWidget {
  const _AddMealView({
    this.onForwardToCoach,
    this.recentMeals = const [],
    this.onOpenCoach,
  });

  final ValueChanged<MealPhotoEstimate>? onForwardToCoach;
  final List<MealEntry> recentMeals;
  final VoidCallback? onOpenCoach;

  @override
  State<_AddMealView> createState() => _AddMealViewState();
}

class _AddMealViewState extends State<_AddMealView> {
  final _picker = ImagePicker();

  String _mimeForName(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.heic')) return 'image/heic';
    return 'image/jpeg';
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        imageQuality: 80,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      await context.read<AddMealCubit>().analyzePhoto(
        imageBytes: bytes,
        mimeType: file.mimeType ?? _mimeForName(file.name),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not access photo. Please try uploading a file.'),
        ),
      );
    }
  }

  void _forwardEstimate(BuildContext context, MealPhotoEstimate estimate) {
    final tagged = estimate.copyWith(
      mealType: context.read<AddMealCubit>().state.mealType,
    );
    if (widget.onForwardToCoach != null) {
      widget.onForwardToCoach!(tagged);
      return;
    }
    try {
      context.read<MealPhotoForwarder>().forward(tagged);
      Navigator.of(context).pop();
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('AI Coach is not connected in this view.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AddMealCubit, AddMealState>(
    builder: (context, state) {
      final cubit = context.read<AddMealCubit>();
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: CustomScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          const AddMealHeader(),
                          const SizedBox(height: 20),
                          MealTypeSelector(
                            selected: state.mealType,
                            onSelected: cubit.selectMealType,
                          ),
                          const SizedBox(height: 16),
                          MealPhotoCard(
                            analyzing: state.analyzingPhoto,
                            estimate: state.photoEstimate,
                            errorMessage: state.photoError,
                            onCamera: () => _pickPhoto(ImageSource.camera),
                            onGallery: () => _pickPhoto(ImageSource.gallery),
                            onUseEstimate: () {
                              if (cubit.applyPhotoEstimate()) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Estimated meal added. You can adjust portions below.',
                                    ),
                                  ),
                                );
                              }
                            },
                            onAskCoach: () {
                              final estimate = state.photoEstimate;
                              if (estimate != null) {
                                _forwardEstimate(context, estimate);
                              }
                            },
                            onClear: cubit.clearPhotoEstimate,
                          ),
                          const SizedBox(height: 16),
                          MealSearchField(onChanged: cubit.search),
                          const SizedBox(height: 12),
                          CoachSuggestionBanner(
                            onTap: () {
                              if (widget.onOpenCoach != null) {
                                widget.onOpenCoach!();
                                return;
                              }
                              try {
                                context
                                    .read<MealPhotoForwarder>()
                                    .onOpenCoach
                                    ?.call();
                                Navigator.of(context).pop();
                              } catch (_) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Open the AI Coach tab for personalized ideas.',
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                          if (widget.recentMeals.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            RecentMealsStrip(
                              meals: widget.recentMeals,
                              onRelog: (meal) {
                                cubit.addCustomFood(
                                  name: meal.name,
                                  servingGrams: meal.servingGrams > 0
                                      ? meal.servingGrams
                                      : 100,
                                  calories: meal.caloriesKcal,
                                  proteinG: meal.proteinG,
                                  carbsG: meal.carbsG,
                                  fatG: meal.fatG,
                                  emoji: '↺',
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Selected ${meal.name} for re-log.',
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                          const SizedBox(height: 18),
                          SuggestedFoodHeader(
                            mealType: state.mealType,
                            filterByMealType: state.filterByMealType,
                            onToggleFilter: cubit.toggleFilterByMealType,
                            onAddCustom: () async {
                              final draft = await showCustomFoodDialog(
                                context,
                                mealType: state.mealType,
                              );
                              if (draft == null || !context.mounted) return;
                              cubit.addCustomFood(
                                name: draft.name,
                                servingGrams: draft.servingGrams,
                                calories: draft.calories,
                                proteinG: draft.proteinG,
                                carbsG: draft.carbsG,
                                fatG: draft.fatG,
                              );
                            },
                          ),
                          const SizedBox(height: 10),
                          for (final food in state.visibleFoods) ...[
                            SuggestedFoodCard(
                              food: food,
                              grams: state.portions[food.name],
                              onToggle: () => cubit.toggleFood(food),
                              onPortionChanged: (grams) =>
                                  cubit.setPortion(food, grams),
                            ),
                            const SizedBox(height: 10),
                          ],
                          if (state.visibleFoods.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 32),
                              child: Text(
                                'No foods found. Try another search.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          const SizedBox(height: 8),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
              AddMealSummaryBar(
                mealType: state.mealType,
                foodCount: state.selectedFoods.length,
                calories: state.calories,
                protein: state.protein,
                carbs: state.carbs,
                fat: state.fat,
                saving: state.saving,
                onSubmit: () async {
                  final saved = await cubit.submit();
                  if (!context.mounted) return;
                  if (saved) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Added to ${state.mealType} log.'),
                      ),
                    );
                    Navigator.of(context).pop();
                  } else if (cubit.state.errorMessage != null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(cubit.state.errorMessage!)),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}
