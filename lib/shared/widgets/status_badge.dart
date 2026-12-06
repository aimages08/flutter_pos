import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

enum StatusTone { success, warning, danger, info, neutral }

class StatusBadge extends StatelessWidget {
  final String label;
  final StatusTone tone;

  const StatusBadge(
      {super.key, required this.label, this.tone = StatusTone.neutral});

  Color get _bg {
    switch (tone) {
      case StatusTone.success:
        return AppColors.success.withValues(alpha: 0.12);
      case StatusTone.warning:
        return AppColors.warning.withValues(alpha: 0.14);
      case StatusTone.danger:
        return AppColors.danger.withValues(alpha: 0.12);
      case StatusTone.info:
        return AppColors.info.withValues(alpha: 0.12);
      case StatusTone.neutral:
        return AppColors.textSecondary.withValues(alpha: 0.12);
    }
  }

  Color get _fg {
    switch (tone) {
      case StatusTone.success:
        return AppColors.success;
      case StatusTone.warning:
        return const Color(0xFFB45309);
      case StatusTone.danger:
        return AppColors.danger;
      case StatusTone.info:
        return AppColors.info;
      case StatusTone.neutral:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration:
          BoxDecoration(color: _bg, borderRadius: BorderRadius.circular(999)),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium!.copyWith(color: _fg),
      ),
    );
  }
}
