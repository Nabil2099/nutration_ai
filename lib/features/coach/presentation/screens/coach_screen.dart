import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../../core/data/models/user_profile.dart';
import '../../../../core/data/services/meal_reader.dart';
import '../../../../core/navigation/meal_photo_forwarder.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../meals/presentation/cubit/add_meal_cubit.dart' show MealSaver;
import '../../data/models/coach_message.dart';
import '../../data/services/ai_coach_service.dart';
import '../cubit/coach_cubit.dart';
import '../cubit/coach_state.dart';
import '../widgets/coach_composer.dart';
import '../widgets/coach_message_bubble.dart';
import '../widgets/sage_status_card.dart';

class CoachScreen extends StatelessWidget {
  const CoachScreen({
    super.key,
    this.profile,
    this.mealReader,
    this.onSaveMeal,
    this.service,
  });

  final UserProfile? profile;
  final MealPeriodReader? mealReader;
  final MealSaver? onSaveMeal;
  final AiCoachService? service;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) {
      final cubit = CoachCubit(
        service: service ?? AiCoachService(),
        profile: profile,
        mealReader: mealReader,
        onSaveMeal: onSaveMeal,
      );
      final uid = profile?.uid;
      if (uid != null && uid.isNotEmpty) {
        cubit.start(uid);
      }
      return cubit;
    },
    child: const _CoachView(),
  );
}

class _CoachView extends StatefulWidget {
  const _CoachView();

  @override
  State<_CoachView> createState() => _CoachViewState();
}

class _CoachViewState extends State<_CoachView> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final _picker = ImagePicker();
  MealPhotoForwarder? _forwarder;

  static const _starterPrompts = [
    (
      label: 'High-protein ideas',
      prompt: 'Suggest 3 quick high-protein meal ideas for my remaining calories today.',
    ),
    (
      label: 'Analyze my macros',
      prompt: 'How are my macros looking today compared to my daily goals?',
    ),
    (
      label: 'Balance my carbs',
      prompt: 'Give me simple tips to balance my carbs and energy today.',
    ),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MealPhotoForwarder? next;
    try {
      next = context.read<MealPhotoForwarder>();
    } catch (_) {
      next = null;
    }
    if (next != _forwarder) {
      _forwarder?.pending.removeListener(_consumeForwardedPhoto);
      _forwarder = next;
      _forwarder?.pending.addListener(_consumeForwardedPhoto);
      _consumeForwardedPhoto();
    }
  }

  void _consumeForwardedPhoto() {
    final estimate = _forwarder?.takePending();
    if (estimate == null) return;
    final mealLabel = estimate.mealType == null
        ? ''
        : ' (${estimate.mealType})';
    final prompt =
        'I uploaded this meal photo$mealLabel. The quick estimate was '
        '${estimate.mealName} (~${estimate.caloriesKcal.round()} kcal, '
        '${estimate.servingGrams.round()}g, '
        'P:${estimate.proteinG.round()}g C:${estimate.carbsG.round()}g F:${estimate.fatG.round()}g). '
        'Can you review it and give me a more accurate breakdown?';
    final fallbackMeal = CoachMealLogSuggestion(
      name: estimate.mealName,
      mealType: (estimate.mealType ?? 'lunch').toLowerCase(),
      servingGrams: estimate.servingGrams,
      caloriesKcal: estimate.caloriesKcal,
      proteinG: estimate.proteinG,
      carbsG: estimate.carbsG,
      fatG: estimate.fatG,
    );
    Future.microtask(() {
      if (!mounted) return;
      context.read<CoachCubit>().ask(
        prompt,
        imageBytes: estimate.imageBytes,
        imageMimeType: estimate.mimeType,
        fallbackMeal: fallbackMeal,
      );
    });
  }

  Future<void> _attachPhoto() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        imageQuality: 80,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      final lower = file.name.toLowerCase();
      final mime =
          file.mimeType ??
          (lower.endsWith('.png')
              ? 'image/png'
              : lower.endsWith('.webp')
              ? 'image/webp'
              : 'image/jpeg');
      await context.read<CoachCubit>().ask(
        'Please estimate the calories and macros for this meal photo.',
        imageBytes: bytes,
        imageMimeType: mime,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open photo picker.')),
      );
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _forwarder?.pending.removeListener(_consumeForwardedPhoto);
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send([String? overrideText]) async {
    final text = overrideText ?? _controller.text;
    if (text.trim().isEmpty) return;
    if (overrideText == null) _controller.clear();
    await context.read<CoachCubit>().ask(text);
    if (!mounted) return;
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<CoachCubit, CoachState>(
    listenWhen: (prev, curr) =>
        (curr.errorMessage != null && curr.errorMessage != prev.errorMessage) ||
        curr.messages.length != prev.messages.length,
    listener: (context, state) {
      if (state.errorMessage != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(state.errorMessage!)));
        context.read<CoachCubit>().clearError();
      } else {
        _scrollToBottom();
      }
    },
    builder: (context, state) {
      final todayLabel =
          'Today • ${DateFormat('h:mm a').format(DateTime.now())}';
      final carbsGoal = state.profile?.dailyGoals.carbsG ?? 220;
      final bottomInset = MediaQuery.paddingOf(context).bottom;

      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: SageStatusCard(
              subtitle: state.meals.isEmpty
                  ? 'Nutrition guardrails active'
                  : 'Synced with ${state.meals.length} logged meal${state.meals.length == 1 ? '' : 's'}',
              onNewChat: state.messages.length > 1
                  ? () => context.read<CoachCubit>().resetChat()
                  : null,
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                ListView(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  children: [
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          todayLabel,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0; i < state.messages.length; i++)
                      CoachMessageBubble(
                        message: state.messages[i],
                        meals: state.meals,
                        carbsGoalG: carbsGoal,
                        onQuickPrompt:
                            !state.sending && i == state.messages.length - 1
                            ? (prompt) => _send(prompt)
                            : null,
                        onAddSuggestedMeal:
                            state.messages[i].suggestedMeal == null
                            ? null
                            : () async {
                                final msg = state.messages[i];
                                final saved = await context
                                    .read<CoachCubit>()
                                    .logSuggestedMeal(msg.id);
                                if (!context.mounted) return;
                                if (saved) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Added ${msg.suggestedMeal!.name} to your log.',
                                      ),
                                    ),
                                  );
                                }
                              },
                      ),
                    if (state.sending) const _ThinkingBubble(),
                  ],
                ),
                // Soft fade-out so scrolling cards never clip harshly against the composer.
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 22,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppColors.background.withValues(alpha: 0),
                            AppColors.background,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (!state.sending && state.messages.length == 1)
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _starterPrompts.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, index) {
                  final item = _starterPrompts[index];
                  return ActionChip(
                    label: Text(
                      item.label,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    backgroundColor: AppColors.primaryContainer,
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    onPressed: () => _send(item.prompt),
                  );
                },
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 10 + bottomInset),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CoachComposer(
                  controller: _controller,
                  sending: state.sending,
                  onSend: _send,
                  onAttachPhoto: _attachPhoto,
                ),
                const SizedBox(height: 5),
                const Text(
                  'AI nutrition guidance only · Not medical advice',
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

class _ThinkingBubble extends StatelessWidget {
  const _ThinkingBubble();

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
    ),
    child: const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 15,
          height: 15,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.primary,
          ),
        ),
        SizedBox(width: 10),
        Text(
          'Sage AI is thinking…',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    ),
  );
}
