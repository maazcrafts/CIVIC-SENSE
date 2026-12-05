import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../data/civic_issue_repository.dart';
import '../data/sample_home_data.dart';
import '../models/complaint_models.dart';
import '../widgets/civic_brand_logo.dart';
import '../widgets/civic_buttons.dart';
import '../widgets/civic_card.dart';
import '../widgets/status_badge.dart';

/// Main Home Dashboard displaying civic reporting actions, category shortcuts,
/// complaint statistics, recent complaints, and nearby issues preview.
class CivicHomeScreen extends StatelessWidget {
  const CivicHomeScreen({
    super.key,
    required this.onReportIssue,
    required this.onCategorySelected,
    required this.onOpenNotifications,
    required this.onViewAllComplaints,
    required this.onExploreNearby,
    required this.onOpenComplaintDetails,
  });

  final VoidCallback onReportIssue;
  final ValueChanged<IssueCategoryItem> onCategorySelected;
  final VoidCallback onOpenNotifications;
  final VoidCallback onViewAllComplaints;
  final VoidCallback onExploreNearby;
  final ValueChanged<ComplaintItem> onOpenComplaintDetails;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _TopHeaderBar(
              unreadCount: SampleHomeData.unreadNotificationCount,
              onNotificationsTap: onOpenNotifications,
            ),
            const SizedBox(height: 20),
            const Text(
              'Good Morning!',
              style: AppTextStyles.displayTitle,
            ),
            const SizedBox(height: 6),
            const Text(
              'Let’s make your city a better place.',
              style: AppTextStyles.subtitle,
            ),
            const SizedBox(height: 20),
            _ReportIssueBanner(onTap: onReportIssue),
            const SizedBox(height: 26),
            const CivicSectionHeader(
              title: 'Issue Categories',
              subtitle: 'Quickly start a report by civic service area',
            ),
            const SizedBox(height: 14),
            _CategoryGrid(
              categories: SampleHomeData.categories,
              onCategoryTap: onCategorySelected,
            ),
            const SizedBox(height: 26),
            const CivicSectionHeader(
              title: 'Complaint Statistics',
              subtitle: 'Overview of your submitted civic reports',
            ),
            const SizedBox(height: 14),
            ListenableBuilder(
              listenable: LocalCivicIssueRepository.instance,
              builder: (context, _) {
                final repo = LocalCivicIssueRepository.instance;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _StatisticsRow(stats: repo.stats),
                    const SizedBox(height: 26),
                    CivicSectionHeader(
                      title: 'Recent Complaints',
                      subtitle: 'Latest status updates from municipal teams',
                      actionLabel: 'View All',
                      onActionTap: onViewAllComplaints,
                    ),
                    const SizedBox(height: 14),
                    ...repo.recentComplaints.map(
                      (complaint) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _RecentComplaintCard(
                          complaint: complaint,
                          onTap: () => onOpenComplaintDetails(complaint),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            CivicSectionHeader(
              title: 'Nearby Issues',
              subtitle: 'Reported civic concerns around your area',
              actionLabel: 'Explore',
              onActionTap: onExploreNearby,
            ),
            const SizedBox(height: 14),
            ...SampleHomeData.nearbyIssues.map(
              (issue) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _NearbyIssueCard(
                  issue: issue,
                  onTap: () => onOpenComplaintDetails(issue),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopHeaderBar extends StatelessWidget {
  const _TopHeaderBar({
    required this.unreadCount,
    required this.onNotificationsTap,
  });

  final int unreadCount;
  final VoidCallback onNotificationsTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: CivicConnectLogo(
            size: 42,
            subtitle: 'Smart Citizen Portal',
          ),
        ),
        const SizedBox(width: 12),
        Material(
          color: AppColors.lightBlueGrey,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onNotificationsTap,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(
                    Icons.notifications_none_rounded,
                    color: AppColors.navy,
                    size: 24,
                  ),
                  if (unreadCount > 0)
                    Positioned(
                      top: 9,
                      right: 10,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: AppColors.amber,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.lightBlueGrey,
                            width: 1.5,
                          ),
                        ),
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

class _ReportIssueBanner extends StatelessWidget {
  const _ReportIssueBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.teal, Color(0xFF117575)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        boxShadow: [
          BoxShadow(
            color: AppColors.teal.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppColors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        color: AppColors.white,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Report an Issue',
                            style: TextStyle(
                              color: AppColors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Fast civic escalation to city teams',
                            style: TextStyle(
                              color: Color(0xFFD7F0F0),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      color: AppColors.white,
                      size: 22,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Notice a pothole, uncollected waste, or damaged streetlight? Capture the details and help authorities act faster.',
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: 0.92),
                    fontSize: 13,
                    height: 1.45,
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

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({
    required this.categories,
    required this.onCategoryTap,
  });

  final List<IssueCategoryItem> categories;
  final ValueChanged<IssueCategoryItem> onCategoryTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 310 ? 2 : 3;
        final rows = <Widget>[];
        for (var i = 0; i < categories.length; i += columns) {
          final slice = categories.skip(i).take(columns).toList();
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var j = 0; j < columns; j++) ...[
                    if (j > 0) const SizedBox(width: 10),
                    Expanded(
                      child: j < slice.length
                          ? _CategoryShortcutCard(
                              category: slice[j],
                              onTap: () => onCategoryTap(slice[j]),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          );
          if (i + columns < categories.length) {
            rows.add(const SizedBox(height: 10));
          }
        }
        return Column(children: rows);
      },
    );
  }
}

class _CategoryShortcutCard extends StatelessWidget {
  const _CategoryShortcutCard({
    required this.category,
    required this.onTap,
  });

  final IssueCategoryItem category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CivicCard(
      onTap: onTap,
      backgroundColor: AppColors.lightBlueGrey,
      borderColor: AppColors.teal.withValues(alpha: 0.12),
      borderRadius: AppSpacing.radiusMd,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      showShadow: false,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.shadow,
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Icon(category.icon, color: AppColors.teal, size: 22),
          ),
          const SizedBox(height: 10),
          Text(
            category.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.navy,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatisticsRow extends StatelessWidget {
  const _StatisticsRow({required this.stats});

  final ComplaintStats stats;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _StatCard(
              label: 'Total Reported',
              value: '${stats.totalReported}',
              icon: Icons.assignment_outlined,
              accentColor: AppColors.navy,
              badgeBg: AppColors.navyTint,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _StatCard(
              label: 'In Progress',
              value: '${stats.inProgress}',
              icon: Icons.autorenew_rounded,
              accentColor: AppColors.amber,
              badgeBg: AppColors.amberTint,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _StatCard(
              label: 'Resolved',
              value: '${stats.resolved}',
              icon: Icons.check_circle_outline_rounded,
              accentColor: AppColors.teal,
              badgeBg: AppColors.tealTint,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accentColor,
    required this.badgeBg,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accentColor;
  final Color badgeBg;

  @override
  Widget build(BuildContext context) {
    return CivicCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      borderRadius: AppSpacing.radiusMd,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accentColor, size: 18),
          ),
          const SizedBox(height: 12),
          Text(value, style: AppTextStyles.statValue),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _RecentComplaintCard extends StatelessWidget {
  const _RecentComplaintCard({
    required this.complaint,
    required this.onTap,
  });

  final ComplaintItem complaint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CivicCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lightBlueGrey,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        complaint.id,
                        style: const TextStyle(
                          color: AppColors.navy,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      complaint.date,
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(status: complaint.status),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            complaint.title,
            style: AppTextStyles.cardTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _InfoTag(
                icon: Icons.label_outline_rounded,
                text: complaint.category,
                iconColor: AppColors.secondaryGrey,
              ),
              _InfoTag(
                icon: Icons.location_on_outlined,
                text: complaint.location,
                iconColor: AppColors.teal,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NearbyIssueCard extends StatelessWidget {
  const _NearbyIssueCard({
    required this.issue,
    required this.onTap,
  });

  final ComplaintItem issue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CivicCard(
      onTap: onTap,
      backgroundColor: AppColors.surfaceSoft,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.lightBlueGrey,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.near_me_outlined,
              color: AppColors.teal,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        issue.title,
                        style: AppTextStyles.cardTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(status: issue.status),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: AppColors.teal,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        issue.location,
                        style: AppTextStyles.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (issue.distanceLabel != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        issue.distanceLabel!,
                        style: const TextStyle(
                          color: AppColors.teal,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoTag extends StatelessWidget {
  const _InfoTag({
    required this.icon,
    required this.text,
    required this.iconColor,
  });

  final IconData icon;
  final String text;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: iconColor),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption,
          ),
        ),
      ],
    );
  }
}
