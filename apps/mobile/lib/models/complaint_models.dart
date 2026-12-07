import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Lifecycle status values for civic complaints displayed on the dashboard.
enum ComplaintStatus {
  submitted('Submitted'),
  underReview('Under Review'),
  assigned('Assigned'),
  inProgress('In Progress'),
  resolved('Resolved'),
  rejected('Rejected'),
  reopened('Reopened');

  const ComplaintStatus(this.label);
  final String label;
}

/// Priority levels available when citizens report a civic issue.
enum IssuePriority {
  low('Low'),
  medium('Medium'),
  high('High'),
  critical('Critical');

  const IssuePriority(this.label);
  final String label;
}

/// Issue category shortcut item for the Home dashboard grid.
class IssueCategoryItem {
  const IssueCategoryItem({
    required this.id,
    required this.title,
    required this.icon,
  });

  final String id;
  final String title;
  final IconData icon;
}

/// Summary statistics shown on the Home dashboard.
class ComplaintStats {
  const ComplaintStats({
    required this.totalReported,
    required this.inProgress,
    required this.resolved,
  });

  final int totalReported;
  final int inProgress;
  final int resolved;
}

/// Complaint record for recent complaints and complaint detail previews.
class ComplaintItem {
  const ComplaintItem({
    required this.id,
    required this.title,
    required this.date,
    required this.category,
    required this.status,
    required this.location,
    required this.description,
    this.distanceLabel,
    this.priority,
    this.department,
    this.photoPath,
    this.photoBytes,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String title;
  final String date;
  final String category;
  final ComplaintStatus status;
  final String location;
  final String description;
  final String? distanceLabel;
  final IssuePriority? priority;
  final String? department;
  final String? photoPath;
  final Uint8List? photoBytes;
  final double? latitude;
  final double? longitude;
}
