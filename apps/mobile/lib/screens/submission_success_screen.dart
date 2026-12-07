import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../models/complaint_models.dart';
import '../widgets/civic_buttons.dart';
import '../widgets/civic_card.dart';
import 'complaint_details_screen.dart';

/// Step 5: Confirmation screen shown after local complaint submission.
class SubmissionSuccessScreen extends StatelessWidget {
  const SubmissionSuccessScreen({
    super.key,
    required this.complaint,
    this.onTrackComplaint,
  });

  final ComplaintItem complaint;
  final ValueChanged<ComplaintItem>? onTrackComplaint;

  void _backToHome(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _trackComplaint(BuildContext context) {
    if (onTrackComplaint != null) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      onTrackComplaint!(complaint);
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ComplaintDetailsScreen(complaint: complaint),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _backToHome(context);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.white,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Column(
              children: [
                const SizedBox(height: 18),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.85, end: 1.0),
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutBack,
                  builder: (context, scale, child) {
                    return Transform.scale(scale: scale, child: child);
                  },
                  child: Container(
                    width: 88,
                    height: 88,
                    decoration: const BoxDecoration(
                      color: AppColors.tealTint,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle_rounded,
                      size: 56,
                      color: AppColors.teal,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Complaint Submitted Successfully',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.displayTitle,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your report has been saved successfully. Keep this reference ID to track updates from your municipal team.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.subtitle,
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.lightBlueGrey,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.teal.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Complaint Reference ID',
                        style: AppTextStyles.caption,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        complaint.id,
                        style: const TextStyle(
                          color: AppColors.navy,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                CivicCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _DetailRow(
                        icon: Icons.title_rounded,
                        label: 'Issue Title',
                        value: complaint.title,
                      ),
                      const Divider(height: 20),
                      _DetailRow(
                        icon: Icons.category_outlined,
                        label: 'Category',
                        value: complaint.category,
                      ),
                      const Divider(height: 20),
                      _DetailRow(
                        icon: Icons.location_on_outlined,
                        label: 'Location',
                        value: complaint.location,
                      ),
                      const Divider(height: 20),
                      _DetailRow(
                        icon: Icons.calendar_today_outlined,
                        label: 'Submission Date',
                        value: complaint.date,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                CivicPrimaryButton(
                  label: 'Track Complaint',
                  icon: Icons.track_changes_rounded,
                  onPressed: () => _trackComplaint(context),
                ),
                const SizedBox(height: 12),
                CivicSecondaryButton(
                  label: 'Back to Home',
                  icon: Icons.home_outlined,
                  onPressed: () => _backToHome(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.teal),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTextStyles.caption),
              const SizedBox(height: 2),
              Text(value, style: AppTextStyles.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}
