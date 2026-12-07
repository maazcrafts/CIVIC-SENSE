import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../models/complaint_models.dart';

/// Pill-shaped complaint status badge using CivicConnect semantic palette.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final ComplaintStatus status;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, IconData icon) = switch (status) {
      ComplaintStatus.inProgress => (
          AppColors.amberTint,
          const Color(0xFFB37416),
          Icons.autorenew_rounded,
        ),
      ComplaintStatus.resolved => (
          AppColors.tealTint,
          AppColors.teal,
          Icons.check_circle_outline_rounded,
        ),
      ComplaintStatus.submitted => (
          AppColors.navyTint,
          AppColors.navy,
          Icons.schedule_rounded,
        ),
      ComplaintStatus.underReview => (
          AppColors.lightBlueGrey,
          AppColors.charcoal,
          Icons.fact_check_outlined,
        ),
      ComplaintStatus.assigned => (
          AppColors.tealTint,
          AppColors.teal,
          Icons.task_alt_rounded,
        ),
      ComplaintStatus.rejected => (
          const Color(0xFFFEE4E2),
          const Color(0xFFB42318),
          Icons.cancel_outlined,
        ),
      ComplaintStatus.reopened => (
          AppColors.amberTint,
          const Color(0xFFB37416),
          Icons.autorenew_rounded,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 5),
          Text(
            status.label,
            style: TextStyle(
              color: fg,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Semantic pill badge for issue priority (Low, Medium, High, Critical).
class PriorityBadge extends StatelessWidget {
  const PriorityBadge({super.key, required this.priority});

  final IssuePriority priority;

  static (Color bg, Color fg, IconData icon) paletteFor(IssuePriority priority) {
    return switch (priority) {
      IssuePriority.low => (
          AppColors.lightBlueGrey,
          AppColors.charcoal,
          Icons.arrow_downward_rounded,
        ),
      IssuePriority.medium => (
          AppColors.tealTint,
          AppColors.teal,
          Icons.drag_handle_rounded,
        ),
      IssuePriority.high => (
          AppColors.amberTint,
          const Color(0xFFB37416),
          Icons.priority_high_rounded,
        ),
      IssuePriority.critical => (
          const Color(0xFFFEE4E2),
          const Color(0xFFB42318),
          Icons.warning_amber_rounded,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = paletteFor(priority);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 4),
          Text(
            priority.label,
            style: TextStyle(
              color: fg,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}