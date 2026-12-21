import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/responsive.dart';

class GreetingHeader extends StatelessWidget {
  const GreetingHeader({
    super.key,
    required this.name,
    required this.date,
    required this.onProfile,
    this.streakDays = 0,
    this.statusLabel = 'On Track',
  });

  final String name;
  final DateTime date;
  final VoidCallback onProfile;
  final int streakDays;
  final String statusLabel;

  static String greetingForHour(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final isOver = statusLabel == 'Over Goal';
    final statusColor = isOver
        ? const Color(0xFFC25B47)
        : AppColors.primaryBright;
    final streakText = streakDays <= 0
        ? 'Start streak'
        : streakDays == 1
        ? '1–day streak'
        : '$streakDays–day streak';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                children: [
                  Text(
                    DateFormat('EEEE, MMM d').format(date),
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.rsp,
                    ),
                  ),
                  Icon(Icons.circle, size: 6.rw, color: statusColor),
                  Text(
                    statusLabel,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12.rsp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${greetingForHour(date.hour)}, $name',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Semantics(
          button: true,
          label: 'Profile',
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onProfile,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: streakDays > 0
                    ? AppColors.mintBadge
                    : AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.local_fire_department_rounded,
                    size: 15,
                    color: streakDays > 0
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    streakText,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: streakDays > 0
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
