import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../widgets/civic_card.dart';

/// Placeholder notifications screen opened from the Home header bell icon.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  static const List<_NotificationEntry> _items = [
    _NotificationEntry(
      title: 'Complaint CC-2026-0418 is In Progress',
      body: 'Road maintenance crew assigned to Sector 17, Vashi Main Road.',
      time: '2 hours ago',
      unread: true,
      icon: Icons.engineering_outlined,
    ),
    _NotificationEntry(
      title: 'Complaint CC-2026-0392 Under Review',
      body: 'Electrical department has acknowledged your streetlight report.',
      time: 'Yesterday',
      unread: true,
      icon: Icons.lightbulb_outline_rounded,
    ),
    _NotificationEntry(
      title: 'Complaint CC-2026-0351 Resolved',
      body: 'Waste collection team closed your report at Sector 9 Market Corner.',
      time: '3 days ago',
      unread: true,
      icon: Icons.check_circle_outline_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Notifications'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: ListView.separated(
          padding: AppSpacing.screenPadding,
          itemCount: _items.length + 1,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index == _items.length) {
              return const Padding(
                padding: EdgeInsets.only(top: 8),
                child: CivicCard(
                  backgroundColor: AppColors.lightBlueGrey,
                  borderColor: Colors.transparent,
                  showShadow: false,
                  child: Row(
                    children: [
                      Icon(
                        Icons.notifications_active_outlined,
                        color: AppColors.teal,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Real-time push alerts and notification preferences will be connected in a later stage.',
                          style: AppTextStyles.caption,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            final item = _items[index];
            return CivicCard(
              backgroundColor:
                  item.unread ? AppColors.surfaceSoft : AppColors.white,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.lightBlueGrey,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(item.icon, color: AppColors.teal, size: 20),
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
                                item.title,
                                style: AppTextStyles.cardTitle,
                              ),
                            ),
                            if (item.unread)
                              Container(
                                width: 8,
                                height: 8,
                                margin: const EdgeInsets.only(top: 5, left: 6),
                                decoration: const BoxDecoration(
                                  color: AppColors.amber,
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(item.body, style: AppTextStyles.subtitle),
                        const SizedBox(height: 6),
                        Text(item.time, style: AppTextStyles.caption),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _NotificationEntry {
  const _NotificationEntry({
    required this.title,
    required this.body,
    required this.time,
    required this.unread,
    required this.icon,
  });

  final String title;
  final String body;
  final String time;
  final bool unread;
  final IconData icon;
}
