import 'package:flutter/material.dart';

import '../models/complaint_models.dart';

/// Static Stage 1 preview data for the CivicConnect Home dashboard and placeholders.
class SampleHomeData {
  SampleHomeData._();

  static const int unreadNotificationCount = 3;

  static const ComplaintStats complaintStats = ComplaintStats(
    totalReported: 15,
    inProgress: 5,
    resolved: 8,
  );

  static const List<IssueCategoryItem> categories = [
    IssueCategoryItem(
      id: 'roads_potholes',
      title: 'Roads and Potholes',
      icon: Icons.edit_road_rounded,
    ),
    IssueCategoryItem(
      id: 'garbage',
      title: 'Garbage',
      icon: Icons.delete_outline_rounded,
    ),
    IssueCategoryItem(
      id: 'water_supply',
      title: 'Water Supply',
      icon: Icons.water_drop_outlined,
    ),
    IssueCategoryItem(
      id: 'streetlights',
      title: 'Streetlights',
      icon: Icons.lightbulb_outline_rounded,
    ),
    IssueCategoryItem(
      id: 'drainage',
      title: 'Drainage',
      icon: Icons.water_damage_outlined,
    ),
    IssueCategoryItem(
      id: 'public_infrastructure',
      title: 'Public Infrastructure',
      icon: Icons.account_balance_outlined,
    ),
  ];

  static const List<ComplaintItem> recentComplaints = [
    ComplaintItem(
      id: 'CIV-2026-0418',
      title: 'Deep pothole near bus stop junction',
      date: '04 Dec 2026',
      category: 'Roads and Potholes',
      status: ComplaintStatus.inProgress,
      location: 'Sector 17, Vashi Main Road',
      description:
          'Large road cavity forming near the southbound bus bay, slowing peak-hour traffic and posing a hazard to two-wheelers.',
    ),
    ComplaintItem(
      id: 'CIV-2026-0392',
      title: 'Non-functional streetlight cluster',
      date: '02 Dec 2026',
      category: 'Streetlights',
      status: ComplaintStatus.underReview,
      location: 'Palm Beach Service Lane, Nerul',
      description:
          'Three consecutive LED poles along the pedestrian walkway have remained unlit since Tuesday evening.',
    ),
    ComplaintItem(
      id: 'CIV-2026-0351',
      title: 'Overflowing community waste bin',
      date: '28 Nov 2026',
      category: 'Garbage',
      status: ComplaintStatus.resolved,
      location: 'Sector 9 Market Corner, Kharghar',
      description:
          'Municipal collection crew cleared the spillover and sanitized the bin enclosure.',
    ),
  ];

  static const List<ComplaintItem> nearbyIssues = [
    ComplaintItem(
      id: 'CIV-2026-0421',
      title: 'Blocked stormwater grate after rain',
      date: '05 Dec 2026',
      category: 'Drainage',
      status: ComplaintStatus.submitted,
      location: 'Central Park North Gate',
      distanceLabel: '280 m away',
      description:
          'Debris has clogged the roadside drain inlet, causing minor water pooling along the curb.',
    ),
    ComplaintItem(
      id: 'CIV-2026-0415',
      title: 'Leaking municipal water valve',
      date: '04 Dec 2026',
      category: 'Water Supply',
      status: ComplaintStatus.inProgress,
      location: 'Civic Plaza Crossroad',
      distanceLabel: '540 m away',
      description:
          'Continuous steady leak from the main distribution valve pit next to the footpath.',
    ),
  ];

  static const List<ComplaintItem> myComplaints = [
    ComplaintItem(
      id: 'CIV-2026-001',
      title: 'Pothole near bus stop',
      date: '03 Dec 2026',
      category: 'Roads and Potholes',
      status: ComplaintStatus.assigned,
      location: 'Sector 15, Vashi',
      description: 'A large pothole has formed near the bus stop on Sector 15, causing commuters to swerve to avoid it.',
      priority: IssuePriority.high,
      department: 'Roads & Traffic Engineering Dept.',
      photoPath: 'assets/images/pothole_sample.jpg',
      latitude: 19.2156,
      longitude: 73.1152,
    ),
    ComplaintItem(
      id: 'CIV-2026-002',
      title: 'Garbage overflowing near market',
      date: '02 Dec 2026',
      category: 'Garbage',
      status: ComplaintStatus.inProgress,
      location: 'Sector 9 Market Area, Kharghar',
      description: 'Household and commercial garbage has been overflowing from the bins near the daily market, attracting pests.',
      priority: IssuePriority.medium,
      department: 'Solid Waste & Sanitation Dept.',
      photoPath: 'assets/images/garbage_sample.jpg',
      latitude: 19.2045,
      longitude: 73.1287,
    ),
    ComplaintItem(
      id: 'CIV-2026-003',
      title: 'Water leakage near residential area',
      date: '30 Nov 2026',
      category: 'Water Supply',
      status: ComplaintStatus.submitted,
      location: 'Sector 7, Nerul',
      description: 'A persistent water leak has been reported near the residential complex on Sector 7, wasting water and causing dampness.',
      priority: IssuePriority.low,
      department: 'Municipal Water Works Division',
      latitude: 19.2212,
      longitude: 73.1101,
    ),
    ComplaintItem(
      id: 'CIV-2026-004',
      title: 'Broken streetlight',
      date: '25 Nov 2026',
      category: 'Streetlights',
      status: ComplaintStatus.underReview,
      location: 'Sector 22, Vashi',
      description: 'Multiple streetlights along the main road are not functioning, creating darkness at night.',
      priority: IssuePriority.high,
      department: 'Street Lighting & Electrical Wing',
      latitude: 19.2305,
      longitude: 73.1052,
    ),
    ComplaintItem(
      id: 'CIV-2026-005',
      title: 'Blocked drainage',
      date: '18 Nov 2026',
      category: 'Drainage',
      status: ComplaintStatus.resolved,
      location: 'Sector 5, CBD Area',
      description: 'Blocked drainage pipe causing water to accumulate during rains. Cleared by municipal crew.',
      priority: IssuePriority.medium,
      department: 'Stormwater & Drainage Cell',
      latitude: 19.2103,
      longitude: 73.1198,
    ),
    ComplaintItem(
      id: 'CIV-2026-006',
      title: 'Reopened: Pothole near bus stop',
      date: '01 Dec 2026',
      category: 'Roads and Potholes',
      status: ComplaintStatus.reopened,
      location: 'Sector 15, Vashi',
      description: 'The pothole has reappeared after prior repair. Requires immediate attention.',
      priority: IssuePriority.critical,
      department: 'Roads & Traffic Engineering Dept.',
      latitude: 19.2156,
      longitude: 73.1152,
    ),
  ];
}
