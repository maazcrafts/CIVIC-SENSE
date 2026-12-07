import 'dart:typed_data';

import 'package:civic_sense/data/civic_issue_repository.dart';
import 'package:civic_sense/models/complaint_models.dart';
import 'package:civic_sense/models/report_draft.dart';
import 'package:civic_sense/screens/ai_review_screen.dart';
import 'package:civic_sense/screens/complaint_details_screen.dart';
import 'package:civic_sense/screens/location_selection_screen.dart';
import 'package:civic_sense/screens/main_shell.dart';
import 'package:civic_sense/screens/photo_upload_screen.dart';
import 'package:civic_sense/screens/report_screen.dart';
import 'package:civic_sense/screens/submission_success_screen.dart';
import 'package:civic_sense/services/location_service.dart';
import 'package:civic_sense/services/civic_api_service.dart';
import 'package:civic_sense/services/media_picker_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Minimal valid 1x1 transparent PNG bytes for testing Image.memory preview.
final Uint8List _samplePngBytes = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

class _FakeMediaPickerService implements MediaPickerService {
  _FakeMediaPickerService({
    this.cameraResult,
    this.galleryResult,
  });

  MediaPickResult? cameraResult;
  MediaPickResult? galleryResult;

  @override
  Future<MediaPickResult> capturePhoto() async {
    return cameraResult ??
        MediaPickResult(
          photo: ReportPhoto(
            path: '/tmp/captured_pothole.jpg',
            name: 'captured_pothole.jpg',
            bytes: _samplePngBytes,
            fromCamera: true,
          ),
        );
  }

  @override
  Future<MediaPickResult> pickFromGallery() async {
    return galleryResult ??
        MediaPickResult(
          photo: ReportPhoto(
            path: '/tmp/gallery_pothole.jpg',
            name: 'gallery_pothole.jpg',
            bytes: _samplePngBytes,
            fromCamera: false,
          ),
        );
  }
}

class _FakeCivicComplaintApi implements CivicComplaintApi {
  @override
  Future<ComplaintItem> submitComplaint(ReportDraft draft) async {
    // Preserve the deterministic widget-test ID while production uses the HTTP API.
    return LocalCivicIssueRepository.instance.submitDraft(draft);
  }
}

class _FakeLocationService implements LocationService {
  _FakeLocationService({this.lookupResult});

  LocationLookupResult? lookupResult;

  @override
  Future<LocationLookupResult> getCurrentLocation() async {
    return lookupResult ??
        const LocationLookupResult(
          location: ReportLocation(
            address: 'Sector 17, Vashi Main Road, Navi Mumbai',
            landmark: 'GPS verified (Near Central Bus Bay)',
            latitude: 19.0760,
            longitude: 72.9986,
            usedCurrentLocation: true,
          ),
        );
  }

  @override
  ReportLocation locationFromPinOffset({
    required double dxFraction,
    required double dyFraction,
  }) {
    return DeviceLocationService().locationFromPinOffset(
      dxFraction: dxFraction,
      dyFraction: dyFraction,
    );
  }

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;

  @override
  List<SuggestedAddress> searchAddresses(String query) {
    return DeviceLocationService().searchAddresses(query);
  }
}

void main() {
  setUp(() {
    LocalCivicIssueRepository.instance.resetForTesting();
    CivicApiService.instance = _FakeCivicComplaintApi();
    MediaPickerService.instance = _FakeMediaPickerService();
    LocationService.instance = _FakeLocationService();
  });

  tearDown(() {
    MediaPickerService.resetToDefault();
    LocationService.resetToDefault();
    CivicApiService.resetForTesting();
  });

  testWidgets('Report form validates required title, category, and description',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: MainShell()));

    await tester.tap(find.text('Report an Issue'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter an issue title'), findsOneWidget);
    expect(find.text('Please select a category'), findsOneWidget);
    expect(find.text('Please describe the issue'), findsOneWidget);
    expect(find.byType(PhotoUploadScreen), findsNothing);
  });

  testWidgets(
      'Home category shortcut pre-selects normalized category on ReportScreen',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: MainShell()));

    await tester.ensureVisible(find.text('Garbage').first);
    await tester.tap(find.text('Garbage').first);
    await tester.pumpAndSettle();

    expect(find.byType(ReportScreen), findsOneWidget);
    expect(find.text('Garbage and Sanitation'), findsOneWidget);
  });

  testWidgets(
      'PhotoUploadScreen handles capture, preview, retake, remove, gallery, and permission denial',
      (tester) async {
    final draft = ReportDraft();

    MediaPickerService.instance = _FakeMediaPickerService(
      cameraResult: const MediaPickResult(
        permissionDenied: true,
        errorMessage: 'Camera permission was denied.',
      ),
      galleryResult: const MediaPickResult(
        permissionDenied: true,
        errorMessage: 'Photo library permission was denied.',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(home: PhotoUploadScreen(draft: draft)),
    );

    await tester.tap(find.text('Capture Photo'));
    await tester.pumpAndSettle();
    expect(find.text('Permission Required'), findsOneWidget);
    expect(find.text('Camera permission was denied.'), findsOneWidget);

    await tester.tap(find.text('Upload from Gallery'));
    await tester.pumpAndSettle();
    expect(find.text('Photo library permission was denied.'), findsOneWidget);

    MediaPickerService.instance = _FakeMediaPickerService();
    await tester.tap(find.text('Upload from Gallery'));
    await tester.pumpAndSettle();
    expect(find.text('gallery_pothole.jpg'), findsOneWidget);
    expect(find.text('Retake Photo'), findsOneWidget);
    expect(find.text('Remove Photo'), findsOneWidget);

    await tester.tap(find.text('Remove Photo'));
    await tester.pumpAndSettle();
    expect(find.text('No photo selected yet'), findsOneWidget);

    MediaPickerService.instance = _FakeMediaPickerService();
    await tester.tap(find.text('Capture Photo'));
    await tester.pumpAndSettle();
    expect(find.text('captured_pothole.jpg'), findsOneWidget);
  });

  testWidgets(
      'LocationSelectionScreen supports current GPS, permission errors, and address search',
      (tester) async {
    final draft = ReportDraft();

    LocationService.instance = _FakeLocationService(
      lookupResult: const LocationLookupResult(
        permissionDenied: true,
        permanentlyDenied: true,
        errorMessage: 'Location permission is permanently denied.',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(home: LocationSelectionScreen(draft: draft)),
    );

    await tester.tap(find.text('Use Current Location'));
    await tester.pumpAndSettle();
    expect(
      find.text('Location permission is permanently denied.'),
      findsOneWidget,
    );
    expect(find.text('Open App Settings'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Palm Beach');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Palm Beach Service Lane, Nerul').last);
    await tester.pumpAndSettle();

    expect(
      find.text('Palm Beach Service Lane, Nerul'),
      findsAtLeastNWidgets(1),
    );
  });

  testWidgets(
      'End-to-end flow: Home -> Report -> Photo -> Location -> AI Review (Edit & Preserved State) -> Submission Success -> Complaint Details',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: MainShell()));

    // Home -> Report
    await tester.tap(find.text('Report an Issue'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('report_title_field')),
      'Broken stormwater grate near bus stop',
    );

    await tester.tap(find.byKey(const Key('report_category_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Drainage').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('High'));
    await tester.tap(find.text('High'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('report_description_field')),
      'Metal grate is broken and water is accumulating on the main road.',
    );

    // Report -> Photo Upload
    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.byType(PhotoUploadScreen), findsOneWidget);

    await tester.tap(find.text('Capture Photo'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Use Photo'));
    await tester.tap(find.text('Use Photo'));
    await tester.pumpAndSettle();

    // Photo Upload -> Location Selection
    expect(find.byType(LocationSelectionScreen), findsOneWidget);
    await tester.tap(find.text('Use Current Location'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Confirm Location'));
    await tester.tap(find.text('Confirm Location'));
    await tester.pumpAndSettle();

    // Location Selection -> AI Review
    expect(find.byType(AiReviewScreen), findsOneWidget);
    expect(
      find.textContaining('Frontend AI Simulation Preview'),
      findsOneWidget,
    );
    expect(find.text('Suggested issue category'), findsOneWidget);
    expect(find.text('Suggested department'), findsOneWidget);
    expect(find.text('Suggested priority'), findsOneWidget);
    expect(find.text('Possible duplicate complaint'), findsOneWidget);
    expect(find.text('Similar existing complaint'), findsOneWidget);

    // Tap Edit -> returns to ReportScreen with all entered data preserved
    await tester.ensureVisible(find.text('Edit'));
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    expect(find.byType(ReportScreen), findsOneWidget);
    expect(
      find.text('Broken stormwater grate near bus stop'),
      findsOneWidget,
    );
    expect(find.text('captured_pothole.jpg'), findsOneWidget);
    expect(
      find.text('Sector 17, Vashi Main Road, Navi Mumbai'),
      findsOneWidget,
    );

    // Continue directly to AI Review and Submit Complaint
    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.byType(AiReviewScreen), findsOneWidget);

    await tester.ensureVisible(find.text('Submit Complaint'));
    await tester.tap(find.text('Submit Complaint'));
    await tester.pumpAndSettle();

    // Submission Success Screen
    expect(find.byType(SubmissionSuccessScreen), findsOneWidget);
    expect(find.text('Complaint Submitted Successfully'), findsOneWidget);
    expect(find.text('CIV-2026-000123'), findsOneWidget);
    expect(
      find.text('Broken stormwater grate near bus stop'),
      findsOneWidget,
    );

    // Track Complaint -> Complaint Details
    await tester.ensureVisible(find.text('Track Complaint'));
    await tester.tap(find.text('Track Complaint'));
    await tester.pumpAndSettle();

    expect(find.byType(ComplaintDetailsScreen), findsOneWidget);
    expect(find.text('CIV-2026-000123'), findsOneWidget);
    expect(find.text('Attached Photograph'), findsOneWidget);

    // Return to MainShell -> verify local state reflects submitted complaint
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(MainShell), findsOneWidget);
    expect(find.text('13'), findsOneWidget);
  });

  testWidgets('Stage 2 reporting screens render without overflow on 320px width',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final draft = ReportDraft(
      title: 'Streetlight pole flickering continuously',
      description:
          'Several streetlight fixtures near the school crossing are flickering.',
      category: ReportCategories.streetlights,
      priority: IssuePriority.high,
      photo: ReportPhoto(
        path: '/tmp/light.jpg',
        name: 'light.jpg',
        bytes: _samplePngBytes,
      ),
      location: const ReportLocation(
        address: 'Sector 17, Vashi Main Road, Navi Mumbai',
        latitude: 19.0760,
        longitude: 72.9986,
      ),
    );

    for (final screen in [
      const ReportScreen(selectedCategoryTitle: ReportCategories.streetlights),
      PhotoUploadScreen(draft: draft),
      LocationSelectionScreen(draft: draft),
      AiReviewScreen(draft: draft),
      SubmissionSuccessScreen(
        complaint: ComplaintItem(
          id: 'CIV-2026-000123',
          title: draft.title,
          date: '05 Dec 2026',
          category: draft.category!,
          status: ComplaintStatus.submitted,
          location: draft.location!.address,
          description: draft.description,
          priority: draft.priority,
          department: 'Street Lighting & Electrical Wing',
          photoBytes: _samplePngBytes,
        ),
      ),
    ]) {
      await tester.pumpWidget(MaterialApp(home: screen));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
