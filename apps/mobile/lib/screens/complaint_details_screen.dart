import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../models/complaint_models.dart';
import '../widgets/civic_buttons.dart';
import '../widgets/civic_card.dart';
import 'feedback_screen.dart';
import 'reopen_complaint_screen.dart';

/// Displays full complaint details with timeline, officer updates, and community support.
class ComplaintDetailsScreen extends StatefulWidget {
  const ComplaintDetailsScreen({
    super.key,
    required this.complaint,
  });

  final ComplaintItem complaint;

  @override
  State<ComplaintDetailsScreen> createState() => _ComplaintDetailsScreenState();
}

class _ComplaintDetailsScreenState extends State<ComplaintDetailsScreen> {
  bool _isSupporting = false;
  Set<String> _supporterIds = {};

  IconData _getTimelineIcon(ComplaintStatus status) {
    return switch (status) {
      ComplaintStatus.submitted => Icons.schedule_rounded,
      ComplaintStatus.underReview => Icons.fact_check_outlined,
      ComplaintStatus.assigned => Icons.task_alt_rounded,
      ComplaintStatus.inProgress => Icons.autorenew_rounded,
      ComplaintStatus.resolved => Icons.check_circle_outline_rounded,
      ComplaintStatus.rejected => Icons.cancel_outlined,
      ComplaintStatus.reopened => Icons.autorenew_rounded,
    };
  }

  Color _indicatorColor(ComplaintStatus status, ComplaintStatus currentStatus) {
    if (status == currentStatus) return AppColors.teal;
    if (_isStageCompleted(status, currentStatus)) return AppColors.teal;
    return AppColors.secondaryGrey;
  }

  bool _isStageCompleted(ComplaintStatus status, ComplaintStatus currentStatus) {
    if (currentStatus == ComplaintStatus.resolved) return true;
    if (status == currentStatus) return false;
    final order = [
      ComplaintStatus.submitted,
      ComplaintStatus.underReview,
      ComplaintStatus.assigned,
      ComplaintStatus.inProgress,
      ComplaintStatus.resolved,
      ComplaintStatus.reopened,
    ];
    final currentIndex = order.indexWhere((s) => s == currentStatus);
    final statusIndex = order.indexWhere((s) => s == status);
    return statusIndex < currentIndex;
  }

  void _toggleSupport() {
    setState(() {
      _isSupporting = true;
    });
    Future.delayed(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      final userId = 'user_${widget.complaint.id}';
      setState(() {
        if (_supporterIds.contains(userId)) {
          _supporterIds.remove(userId);
        } else {
          _supporterIds.add(userId);
        }
        _isSupporting = false;
      });
    });
  }

  bool _hasSupported(String userId) => _supporterIds.contains(userId);

  @override
  Widget build(BuildContext context) {
    final currentStatus = widget.complaint.status;

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: Text('Complaint ${widget.complaint.id}'),
        foregroundColor: AppColors.navy,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildComplaintHeader(),
            const SizedBox(height: 24),
            _buildTimeline(currentStatus),
            const SizedBox(height: 24),
            _buildMetaInfo(currentStatus),
            const SizedBox(height: 24),
            _buildOfficerUpdateCard(),
            const SizedBox(height: 24),
            _buildResolutionSection(currentStatus),
            const SizedBox(height: 24),
            _buildCommunitySupport(),
            const SizedBox(height: 32),
            CivicSecondaryButton(
              label: 'Close',
              icon: Icons.close_rounded,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComplaintHeader() {
    final currentStatus = widget.complaint.status;
    final priorityBadge = widget.complaint.priority != null
        ? Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _priorityColor(currentPriority: widget.complaint.priority!),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                widget.complaint.priority!.label,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          )
        : const SizedBox.shrink();

    return CivicCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          Text(
            widget.complaint.title,
            style: AppTextStyles.headline,
          ),
          const SizedBox(height: 4),
          priorityBadge,
          const SizedBox(height: 12),
          _buildStatusRow(currentStatus),
          const SizedBox(height: 16),
          _buildImagePlaceholder(),
          const SizedBox(height: 12),
          Text(
            widget.complaint.description,
            style: AppTextStyles.body,
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Color _priorityColor({required IssuePriority currentPriority}) {
    return switch (currentPriority) {
      IssuePriority.low => AppColors.lightBlueGrey,
      IssuePriority.medium => AppColors.tealTint,
      IssuePriority.high => AppColors.amberTint,
      IssuePriority.critical => const Color(0xFFFEE4E2),
    };
  }

  Widget _buildStatusRow(ComplaintStatus status) {
    final (Color bg, Color fg, IconData icon) = switch (status) {
      ComplaintStatus.inProgress => (AppColors.amberTint, const Color(0xFFB37416), Icons.autorenew_rounded),
      ComplaintStatus.resolved => (AppColors.tealTint, AppColors.teal, Icons.check_circle_outline_rounded),
      ComplaintStatus.submitted => (AppColors.navyTint, AppColors.navy, Icons.schedule_rounded),
      ComplaintStatus.underReview => (AppColors.lightBlueGrey, AppColors.charcoal, Icons.fact_check_outlined),
      ComplaintStatus.assigned => (AppColors.tealTint, AppColors.teal, Icons.task_alt_rounded),
      ComplaintStatus.rejected => (const Color(0xFFFEE4E2), const Color(0xFFB42318), Icons.cancel_outlined),
      ComplaintStatus.reopened => (AppColors.amberTint, const Color(0xFFB37416), Icons.autorenew_rounded),
    };

    return Row(
      children: [
        Container(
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
                style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        const Spacer(),
        const Icon(Icons.arrow_right_rounded, size: 16, color: AppColors.secondaryGrey),
      ],
    );
  }

  Widget _buildImagePlaceholder() {
    return CivicCard(
      child: Container(
        height: 180,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.lightBlueGrey,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Text(
            'Complaint Image Preview',
            style: TextStyle(color: AppColors.secondaryGrey, fontSize: 12),
          ),
        ),
      ),
    );
  }

  Widget _buildTimeline(ComplaintStatus currentStatus) {
    final stages = [
      {'label': 'Submitted', 'status': ComplaintStatus.submitted},
      {'label': 'Under Review', 'status': ComplaintStatus.underReview},
      {'label': 'Assigned', 'status': ComplaintStatus.assigned},
      {'label': 'In Progress', 'status': ComplaintStatus.inProgress},
      {'label': 'Resolved', 'status': ComplaintStatus.resolved},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(stages.length, (index) {
        final stage = stages[index];
        final label = stage['label'] as String;
        final s = stage['status'] as ComplaintStatus;
        final isCurrent = s == currentStatus;
        final isCompleted = _isStageCompleted(s, currentStatus);
        final indicatorColor = _indicatorColor(s, currentStatus);

        final bool showCheck = isCompleted || currentStatus == ComplaintStatus.resolved;

        return Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Indicator circle
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: indicatorColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Center(
                  child: Icon(
                    _getTimelineIcon(s),
                    size: 18,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Label
              Text(
                label,
                style: TextStyle(
                  color: AppColors.charcoal,
                  fontSize: 13,
                  fontWeight: isCompleted || isCurrent ? FontWeight.w700 : FontWeight.normal,
                ),
              ),
              const Spacer(),
              // Description/date
              Text(
                _getStageDescription(s),
                style: TextStyle(
                  color: AppColors.secondaryGrey,
                  fontSize: 11,
                  fontWeight: FontWeight.normal,
                ),
              ),
              if (showCheck)
                const Padding(
                  padding: EdgeInsets.only(left: 8),
                  child: Icon(Icons.check_rounded, size: 14, color: AppColors.teal),
                ),
            ],
          ),
        );
      }),
    );
  }

  String _getStageDescription(ComplaintStatus status) {
    return switch (status) {
      ComplaintStatus.submitted => 'Complaint received and logged',
      ComplaintStatus.underReview => 'Municipal team reviewing the issue',
      ComplaintStatus.assigned => 'Issue assigned to department',
      ComplaintStatus.inProgress => 'Work in progress by assigned team',
      ComplaintStatus.resolved => 'Issue has been resolved',
      ComplaintStatus.rejected => 'Complaint was rejected. Review the municipal response.',
      ComplaintStatus.reopened => 'Complaint reopened for follow-up',
    };
  }

  Widget _buildMetaInfo(ComplaintStatus currentStatus) {
    return CivicCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Details', style: AppTextStyles.sectionTitle),
          const SizedBox(height: 12),
          _metaRow(
            icon: Icons.category_outlined,
            label: 'Category',
            value: widget.complaint.category,
          ),
          const SizedBox(height: 8),
          _metaRow(
            icon: Icons.location_on_outlined,
            label: 'Location',
            value: widget.complaint.location,
          ),
          const SizedBox(height: 8),
          _metaRow(
            icon: Icons.calendar_today_outlined,
            label: 'Submitted On',
            value: widget.complaint.date,
          ),
          const SizedBox(height: 8),
          if (widget.complaint.priority != null) ...[
            const SizedBox(height: 8),
            _metaRow(
              icon: Icons.priority_high_outlined,
              label: 'Priority',
              value: widget.complaint.priority!.label,
            ),
          ],
          const SizedBox(height: 8),
          _metaRow(
            icon: Icons.account_balance_outlined,
            label: 'Assigned Department',
            value: widget.complaint.department ?? 'Not yet assigned',
          ),
          const SizedBox(height: 8),
          _metaRow(
            icon: Icons.schedule_outlined,
            label: 'Current Status',
            value: currentStatus.label,
          ),
        ],
      ),
    );
  }

  Widget _metaRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: AppColors.teal),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '$label: ',
            style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        Text(
          value,
          style: AppTextStyles.body.copyWith(fontSize: 13),
        ),
      ],
    );
  }

  Widget _buildOfficerUpdateCard() {
    return CivicCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: Icon(Icons.person_outlined, color: AppColors.teal),
            title: Text('Assigned Department'),
            subtitle: Text('Roads & Traffic Engineering Dept.'),
          ),
          const Divider(height: 24),
          _buildOfficerUpdateTile(),
        ],
      ),
    );
  }

  Widget _buildOfficerUpdateTile() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Officer Update',
          style: AppTextStyles.caption,
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.lightBlueGrey,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Text(
            'Issue has been assigned to the Roads & Traffic Engineering Dept. '
            'for assessment. Initial inspection scheduled within 48 hours.',
            style: AppTextStyles.body,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Icon(Icons.remove_circle_outlined, size: 16, color: AppColors.secondaryGrey),
            const SizedBox(width: 4),
            const Text('Last updated: 02 Dec 2026, 09:15 AM'),
            const Spacer(),
            Text('+2 days', style: AppTextStyles.caption.copyWith(color: AppColors.teal)),
          ],
        ),
      ],
    );
  }

  Widget _buildResolutionSection(ComplaintStatus currentStatus) {
    final isResolved = currentStatus == ComplaintStatus.resolved;

    return CivicCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Resolution', style: AppTextStyles.sectionTitle),
          const SizedBox(height: 12),
          _buildBeforeAfterImages(),
          const SizedBox(height: 16),
          _buildResolutionRemarks(),
          const SizedBox(height: 16),
          _buildResolutionDate(),
          const SizedBox(height: 24),
          if (isResolved) _buildFeedbackOption() else _buildReopenOption(),
        ],
      ),
    );
  }

  Widget _buildBeforeAfterImages() {
    return Row(
      children: [
        Expanded(
          child: _buildImagePlaceholder(),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildImagePlaceholder(),
        ),
      ],
    );
  }

  Widget _buildResolutionRemarks() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Resolution Remarks',
          style: AppTextStyles.caption,
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.lightBlueGrey,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Text(
            'The issue has been resolved by replacing the damaged streetlight '
            'and testing the electrical circuit. All circuits are now functioning '
            'correctly.',
            style: AppTextStyles.body,
          ),
        ),
      ],
    );
  }

  Widget _buildResolutionDate() {
    return Row(
      children: [
        const Icon(Icons.calendar_today_outlined, size: 16, color: AppColors.secondaryGrey),
        const SizedBox(width: 4),
        const Text('Resolved on: '),
        const Text(
          '05 Dec 2026',
          style: AppTextStyles.body,
        ),
      ],
    );
  }

  Widget _buildCommunitySupport() {
    final count = _supporterIds.length;

    return CivicCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: Icon(Icons.people_outlined, color: AppColors.teal),
            title: Text('Supporters'),
            subtitle: Text('$count people are supporting this issue'),
          ),
          const Divider(height: 24),
          _buildSupportButton(),
        ],
      ),
    );
  }

  Widget _buildSupportButton() {
    final userId = 'user_${widget.complaint.id}';
    final hasSupported = _hasSupported(userId);
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton(
        onPressed: _isSupporting ? null : _toggleSupport,
        style: FilledButton.styleFrom(
          backgroundColor: hasSupported ? AppColors.lightBlueGrey : AppColors.teal,
          foregroundColor: hasSupported ? AppColors.navy : AppColors.white,
          disabledBackgroundColor: AppColors.lightBlueGrey,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
        child: _isSupporting
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.teal),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(hasSupported ? Icons.check_circle_rounded : Icons.favorite_border_rounded, size: 20),
                  const SizedBox(width: 6),
                  Text(
                    hasSupported ? 'Remove Support' : 'Support This Issue',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildFeedbackOption() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          leading: Icon(Icons.feedback_outlined, color: AppColors.teal),
          title: Text('Was this resolution helpful?'),
          subtitle: Text('Submit feedback on the resolution'),
        ),
        const Divider(height: 16),
        _buildFeedbackActions(),
      ],
    );
  }

  Widget _buildFeedbackActions() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => FeedbackScreen(complaint: widget.complaint))),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.navy,
              side: const BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
            ),
            child: const Text('Yes, helpful'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton(
            onPressed: () {},
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.amberTint,
              side: const BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
            ),
            child: const Text('No, not helpful'),
          ),
        ),
      ],
    );
  }

  Widget _buildReopenOption() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          leading: Icon(Icons.restart_alt_outlined, color: AppColors.amber),
          title: Text('Reopen Complaint'),
          subtitle: Text('The complaint was not properly resolved. Reopen the issue.'),
        ),
        const Divider(height: 16),
        ListTile(
          leading: Icon(Icons.message_outlined, color: AppColors.teal),
          title: Text('Add Feedback'),
          subtitle: Text('Add your comments about the resolution'),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ReopenComplaintScreen(complaint: widget.complaint))),
        ),
      ],
    );
  }
}
