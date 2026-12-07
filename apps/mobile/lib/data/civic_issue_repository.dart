import 'package:flutter/foundation.dart';

import '../models/complaint_models.dart';
import '../models/report_draft.dart';
import 'sample_home_data.dart';

/// Repository abstraction designed so Stage 2 local state can be swapped for
/// backend API calls in a later stage without rewriting UI flows.
abstract class CivicIssueRepository extends ChangeNotifier {
  List<ComplaintItem> get myComplaints;
  List<ComplaintItem> get recentComplaints;
  ComplaintStats get stats;

  AiReviewResult simulateAiReview(ReportDraft draft);
  ComplaintItem submitDraft(ReportDraft draft);
}

/// Local in-memory implementation for Stage 2 prototype reporting and tracking.
class LocalCivicIssueRepository extends CivicIssueRepository {
  LocalCivicIssueRepository._() {
    _resetState();
  }

  static final LocalCivicIssueRepository instance =
      LocalCivicIssueRepository._();

  late List<ComplaintItem> _myComplaints;
  late int _extraReportedCount;
  late int _sequenceNumber;

  void _resetState() {
    _myComplaints = List<ComplaintItem>.from(SampleHomeData.recentComplaints);
    _extraReportedCount = 0;
    _sequenceNumber = 123;
  }

  @visibleForTesting
  void resetForTesting() {
    _resetState();
    notifyListeners();
  }

  @override
  List<ComplaintItem> get myComplaints => List.unmodifiable(_myComplaints);

  @override
  List<ComplaintItem> get recentComplaints =>
      List.unmodifiable(_myComplaints.take(3));

  @override
  ComplaintStats get stats => ComplaintStats(
        totalReported:
            SampleHomeData.complaintStats.totalReported + _extraReportedCount,
        inProgress: SampleHomeData.complaintStats.inProgress,
        resolved: SampleHomeData.complaintStats.resolved,
      );

  /// Generates unique local sample IDs in the CIV-2026-000123 format.
  String generateComplaintId({DateTime? now}) {
    final year = (now ?? DateTime.now()).year;
    final padded = _sequenceNumber.toString().padLeft(6, '0');
    _sequenceNumber += 1;
    return 'CIV-$year-$padded';
  }

  static const Map<String, String> _departmentByCategory = {
    ReportCategories.roadsAndPotholes: 'Roads & Traffic Engineering Dept.',
    ReportCategories.garbageAndSanitation: 'Solid Waste & Sanitation Dept.',
    ReportCategories.waterSupply: 'Municipal Water Works Division',
    ReportCategories.drainage: 'Stormwater & Drainage Cell',
    ReportCategories.streetlights: 'Street Lighting & Electrical Wing',
    ReportCategories.publicInfrastructure: 'Public Works & Civic Assets Dept.',
    ReportCategories.other: 'General Municipal Grievance Cell',
  };

  /// Performs deterministic frontend-only AI simulation (no backend/ML call).
  @override
  AiReviewResult simulateAiReview(ReportDraft draft) {
    final combinedText =
        '${draft.title} ${draft.description}'.toLowerCase().trim();
    final chosenCategory = draft.category ?? ReportCategories.other;

    // Infer suggested category from keywords when relevant, else keep user's choice.
    String suggestedCategory = chosenCategory;
    if (combinedText.contains('pothole') ||
        combinedText.contains('road') ||
        combinedText.contains('asphalt')) {
      suggestedCategory = ReportCategories.roadsAndPotholes;
    } else if (combinedText.contains('garbage') ||
        combinedText.contains('waste') ||
        combinedText.contains('trash') ||
        combinedText.contains('bin')) {
      suggestedCategory = ReportCategories.garbageAndSanitation;
    } else if (combinedText.contains('water') ||
        combinedText.contains('pipe') ||
        combinedText.contains('valve') ||
        combinedText.contains('leak')) {
      suggestedCategory = ReportCategories.waterSupply;
    } else if (combinedText.contains('drain') ||
        combinedText.contains('sewer') ||
        combinedText.contains('flood') ||
        combinedText.contains('stormwater')) {
      suggestedCategory = ReportCategories.drainage;
    } else if (combinedText.contains('light') ||
        combinedText.contains('lamp') ||
        combinedText.contains('pole') ||
        combinedText.contains('dark')) {
      suggestedCategory = ReportCategories.streetlights;
    } else if (combinedText.contains('bench') ||
        combinedText.contains('park') ||
        combinedText.contains('footpath') ||
        combinedText.contains('bridge')) {
      suggestedCategory = ReportCategories.publicInfrastructure;
    }

    // Suggest priority based on urgency cues, defaulting to at least user's choice.
    IssuePriority suggestedPriority = draft.priority;
    if (combinedText.contains('danger') ||
        combinedText.contains('accident') ||
        combinedText.contains('exposed wire') ||
        combinedText.contains('collapsed')) {
      suggestedPriority = IssuePriority.critical;
    } else if (combinedText.contains('overflow') ||
        combinedText.contains('deep') ||
        combinedText.contains('blocked') ||
        combinedText.contains('major')) {
      if (suggestedPriority == IssuePriority.low ||
          suggestedPriority == IssuePriority.medium) {
        suggestedPriority = IssuePriority.high;
      }
    }

    final department = _departmentByCategory[suggestedCategory] ??
        'General Municipal Grievance Cell';

    // Find a similar existing complaint for duplicate awareness.
    final candidates = [..._myComplaints, ...SampleHomeData.nearbyIssues];
    ComplaintItem? similar;
    for (final item in candidates) {
      final normalizedItemCat = ReportCategories.normalize(item.category);
      final sameCategory = normalizedItemCat == suggestedCategory ||
          normalizedItemCat == chosenCategory;
      final sameLocality = draft.location != null &&
          item.location.toLowerCase().contains(
                draft.location!.address.split(',').first.trim().toLowerCase(),
              );
      if (sameCategory || sameLocality) {
        similar = item;
        break;
      }
    }
    similar ??= candidates.isNotEmpty ? candidates.first : null;

    final possibleDuplicate = similar != null &&
        (ReportCategories.normalize(similar.category) == suggestedCategory ||
            (draft.location != null &&
                similar.location.toLowerCase().contains(
                      draft.location!.address
                          .split(',')
                          .first
                          .trim()
                          .toLowerCase(),
                    )));

    final note = possibleDuplicate
        ? 'A nearby or same-category report (${similar.id}) is already active. You can still submit if this is a distinct issue.'
        : 'Categorization and municipal routing look consistent with similar civic reports.';

    return AiReviewResult(
      suggestedCategory: suggestedCategory,
      suggestedDepartment: department,
      suggestedPriority: suggestedPriority,
      possibleDuplicate: possibleDuplicate,
      confidenceNote: note,
      similarComplaint: similar,
    );
  }

  /// Add a server-confirmed complaint to the in-memory UI cache.
  /// The database remains the source of truth; this only updates the current session.
  void recordServerComplaint(ComplaintItem complaint) {
    if (_myComplaints.any((item) => item.id == complaint.id)) return;
    _myComplaints.insert(0, complaint);
    _extraReportedCount += 1;
    notifyListeners();
  }

  @override
  ComplaintItem submitDraft(ReportDraft draft) {
    final now = DateTime.now();
    final id = generateComplaintId(now: now);
    final category = draft.category ?? ReportCategories.other;
    final department =
        _departmentByCategory[category] ?? 'General Municipal Grievance Cell';
    final locationLabel =
        draft.location?.address ?? 'Sector 17, Civic Center Area';

    final created = ComplaintItem(
      id: id,
      title: draft.title.trim(),
      date: formatDisplayDate(now),
      category: category,
      status: ComplaintStatus.submitted,
      location: locationLabel,
      description: draft.description.trim(),
      priority: draft.priority,
      department: department,
      photoPath: draft.photo?.path,
      photoBytes: draft.photo?.bytes,
      latitude: draft.location?.latitude,
      longitude: draft.location?.longitude,
    );

    _myComplaints.insert(0, created);
    _extraReportedCount += 1;
    notifyListeners();
    return created;
  }

  static String formatDisplayDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final day = date.day.toString().padLeft(2, '0');
    final month = months[date.month - 1];
    return '$day $month ${date.year}';
  }
}
