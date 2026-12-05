import 'dart:typed_data';

import 'complaint_models.dart';

/// Canonical reporting categories for Stage 2 and helpers for mapping Stage 1 shortcuts.
class ReportCategories {
  ReportCategories._();

  static const String roadsAndPotholes = 'Roads and Potholes';
  static const String garbageAndSanitation = 'Garbage and Sanitation';
  static const String waterSupply = 'Water Supply';
  static const String drainage = 'Drainage';
  static const String streetlights = 'Streetlights';
  static const String publicInfrastructure = 'Public Infrastructure';
  static const String other = 'Other';

  static const List<String> all = [
    roadsAndPotholes,
    garbageAndSanitation,
    waterSupply,
    drainage,
    streetlights,
    publicInfrastructure,
    other,
  ];

  /// Maps Stage 1 dashboard category labels onto Stage 2 form categories.
  static String? normalize(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final trimmed = raw.trim();
    if (all.contains(trimmed)) return trimmed;
    if (trimmed.toLowerCase() == 'garbage') return garbageAndSanitation;
    return other;
  }
}

/// Selected photograph metadata and bytes retained in the local reporting draft.
class ReportPhoto {
  const ReportPhoto({
    required this.path,
    required this.name,
    this.bytes,
    this.fromCamera = false,
  });

  final String path;
  final String name;
  final Uint8List? bytes;
  final bool fromCamera;
}

/// Selected issue location retained in the local reporting draft.
class ReportLocation {
  const ReportLocation({
    required this.address,
    required this.latitude,
    required this.longitude,
    this.landmark,
    this.usedCurrentLocation = false,
  });

  final String address;
  final double latitude;
  final double longitude;
  final String? landmark;
  final bool usedCurrentLocation;

  String get formattedCoordinates =>
      '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}';
}

/// Frontend-only simulated AI review output shown before final complaint submission.
class AiReviewResult {
  const AiReviewResult({
    required this.suggestedCategory,
    required this.suggestedDepartment,
    required this.suggestedPriority,
    required this.possibleDuplicate,
    required this.confidenceNote,
    this.similarComplaint,
  });

  final String suggestedCategory;
  final String suggestedDepartment;
  final IssuePriority suggestedPriority;
  final bool possibleDuplicate;
  final String confidenceNote;
  final ComplaintItem? similarComplaint;
}

/// Mutable in-progress civic issue report state preserved across Stage 2 screens.
class ReportDraft {
  ReportDraft({
    this.title = '',
    this.description = '',
    this.category,
    this.priority = IssuePriority.medium,
    this.photo,
    this.location,
    this.visitedPhotoStep = false,
  });

  String title;
  String description;
  String? category;
  IssuePriority priority;
  ReportPhoto? photo;
  ReportLocation? location;
  bool visitedPhotoStep;

  ReportDraft copyWith({
    String? title,
    String? description,
    String? category,
    bool clearCategory = false,
    IssuePriority? priority,
    ReportPhoto? photo,
    bool clearPhoto = false,
    ReportLocation? location,
    bool clearLocation = false,
    bool? visitedPhotoStep,
  }) {
    return ReportDraft(
      title: title ?? this.title,
      description: description ?? this.description,
      category: clearCategory ? null : (category ?? this.category),
      priority: priority ?? this.priority,
      photo: clearPhoto ? null : (photo ?? this.photo),
      location: clearLocation ? null : (location ?? this.location),
      visitedPhotoStep: visitedPhotoStep ?? this.visitedPhotoStep,
    );
  }

  void clear() {
    title = '';
    description = '';
    category = null;
    priority = IssuePriority.medium;
    photo = null;
    location = null;
    visitedPhotoStep = false;
  }
}
