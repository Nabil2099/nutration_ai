import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/home/presentation/cubit/home_cubit.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/meals/presentation/screens/add_meal_screen.dart';
import '../theme/app_colors.dart';
import '../theme/responsive.dart';
import 'main_destination.dart';
import 'meal_photo_forwarder.dart';

class TeamScreens {
  const TeamScreens({this.analytics, this.coach, this.profile, this.addMeal});

  final WidgetBuilder? analytics;
  final WidgetBuilder? coach;
  final WidgetBuilder? profile;
  final WidgetBuilder? addMeal;

  TeamScreens withProfileFallback(WidgetBuilder fallback) => TeamScreens(
    analytics: analytics,
    coach: coach,
    profile: profile ?? fallback,
    addMeal: addMeal,
  );
}

class MainShell extends StatefulWidget {
  const MainShell({super.key, this.screens = const TeamScreens()});

  final TeamScreens screens;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  MainDestination _selected = MainDestination.home;
  MainDestination _previous = MainDestination.home;
  MealPhotoForwarder? _forwarder;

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
      if (_forwarder?.onOpenCoach != null) {
        _forwarder!.onOpenCoach = null;
      }
      _forwarder = next;
      _forwarder?.onOpenCoach = () {
        if (mounted) _select(MainDestination.coach);
      };
    }
  }

  @override
  void dispose() {
    if (_forwarder?.onOpenCoach != null) {
      _forwarder!.onOpenCoach = null;
    }
    super.dispose();
  }

  void _select(MainDestination destination) {
    if (_selected == destination) return;
    HapticFeedback.selectionClick();
    setState(() {
      if (_selected != MainDestination.coach) {
        _previous = _selected;
      }
      _selected = destination;
    });
  }

  void _log() {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: widget.screens.addMeal ?? (_) => const AddMealScreen(),
      ),
    );
  }

  void _showDailySummarySheet() {
    HomeCubit? homeCubit;
    try {
      homeCubit = context.read<HomeCubit>();
    } catch (_) {
      homeCubit = null;
    }
    final state = homeCubit?.state;
    final summary = state?.summary;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.mintBadge,
                    child: Icon(
                      Icons.notifications_active_outlined,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ),
                  SizedBox(width: 12),
                  Text(
                    'Daily Check-In',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (summary == null)
                const Text(
                  'Connect your meal log or add your first meal to see today’s progress.',
                  style: TextStyle(color: AppColors.textSecondary),
                )
              else ...[
                _SummaryRow(
                  icon: Icons.local_fire_department_rounded,
                  label: 'Streak',
                  value: summary.streakDays == 0
                      ? 'Start today!'
                      : '${summary.streakDays} day${summary.streakDays == 1 ? '' : 's'}',
                ),
                const SizedBox(height: 10),
                _SummaryRow(
                  icon: Icons.bolt_rounded,
                  label: 'Remaining Calories',
                  value: summary.remainingCalories < 0
                      ? '${summary.remainingCalories.abs().round()} kcal over'
                      : '${summary.remainingCalories.round()} kcal left',
                ),
                const SizedBox(height: 10),
                _SummaryRow(
                  icon: Icons.fitness_center_rounded,
                  label: 'Protein Gap',
                  value: (summary.goals.proteinG - summary.proteinConsumedG) > 0
                      ? '${(summary.goals.proteinG - summary.proteinConsumedG).round()}g remaining'
                      : 'Target hit!',
                ),
                const SizedBox(height: 10),
                _SummaryRow(
                  icon: Icons.water_drop_rounded,
                  label: 'Hydration',
                  value:
                      '${state!.waterCups} / ${state.waterTargetCups} glasses',
                ),
              ],
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  _log();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Log a Meal'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isCoach = _selected == MainDestination.coach;
    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: !isCoach,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleSpacing: isCoach ? 0 : 20,
        leading: isCoach
            ? IconButton(
                onPressed: () => _select(_previous),
                tooltip: 'Back',
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: AppColors.textPrimary,
                ),
              )
            : null,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: AppColors.mintBadge,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.eco_outlined,
                size: 19,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                switch (_selected) {
                  MainDestination.home => 'Home Dashboard',
                  MainDestination.analytics => 'Analytics',
                  MainDestination.coach => 'AI Coach',
                  MainDestination.profile => 'Profile',
                },
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _showDailySummarySheet,
            tooltip: 'Daily summary',
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 4),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: IconButton(
              onPressed: () => _select(MainDestination.profile),
              tooltip: 'Open profile',
              style: IconButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(36, 36),
              ),
              icon: const Icon(Icons.person_outline, size: 18),
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _selected.index,
        children: [
          HomeScreen(
            onLog: _log,
            onProfile: () => _select(MainDestination.profile),
            onCoach: () => _select(MainDestination.coach),
          ),
          widget.screens.analytics?.call(context) ??
              const IntegrationPlaceholder(name: 'Analytics'),
          widget.screens.coach?.call(context) ??
              const IntegrationPlaceholder(name: 'AI Coach'),
          widget.screens.profile?.call(context) ??
              const IntegrationPlaceholder(name: 'Profile'),
        ],
      ),
      bottomNavigationBar: isCoach
          ? null
          : Material(
              type: MaterialType.transparency,
              child: SafeArea(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16.rw, 4.rh, 16.rw, 12.rh),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(36.rr),
                      border: Border.all(
                        color: AppColors.border.withValues(alpha: 0.8),
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1F0A5438),
                          blurRadius: 28,
                          offset: Offset(0, 10),
                        ),
                        BoxShadow(
                          color: Color(0x0A000000),
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: 6.rw,
                      vertical: 8.rh,
                    ),
                    child: Row(
                      children: [
                        _destination(
                          MainDestination.home,
                          Icons.home_rounded,
                          'Home',
                        ),
                        _destination(
                          MainDestination.analytics,
                          Icons.bar_chart_rounded,
                          'Analytics',
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: IconButton.filled(
                            onPressed: _log,
                            tooltip: 'Add Meal',
                            icon: const Icon(Icons.add, size: 28),
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(50, 50),
                            ),
                          ),
                        ),
                        _destination(
                          MainDestination.coach,
                          Icons.auto_awesome_outlined,
                          'AI Coach',
                        ),
                        _destination(
                          MainDestination.profile,
                          Icons.person_outline,
                          'Profile',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _destination(
    MainDestination destination,
    IconData icon,
    String label,
  ) {
    final selected = _selected == destination;
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        label: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: () => _select(destination),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: selected ? AppColors.primaryContainer : Colors.transparent,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected ? AppColors.primary : AppColors.textSecondary,
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
      color: AppColors.cardTint,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    ),
  );
}

class IntegrationPlaceholder extends StatelessWidget {
  const IntegrationPlaceholder({
    super.key,
    required this.name,
    this.standalone = false,
  });

  final String name;
  final bool standalone;

  @override
  Widget build(BuildContext context) {
    final body = Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          '$name integration pending. This screen is owned by another team member.',
          textAlign: TextAlign.center,
        ),
      ),
    );
    return standalone
        ? Scaffold(
            appBar: AppBar(title: Text(name)),
            body: body,
          )
        : body;
  }
}
