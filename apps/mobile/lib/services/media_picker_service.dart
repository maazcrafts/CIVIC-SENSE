import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../models/report_draft.dart';

/// Outcome of a camera or gallery photo selection request.
class MediaPickResult {
  const MediaPickResult({
    this.photo,
    this.cancelled = false,
    this.permissionDenied = false,
    this.errorMessage,
  });

  final ReportPhoto? photo;
  final bool cancelled;
  final bool permissionDenied;
  final String? errorMessage;
}

/// Abstract media picker service to enable clean testing and future extensions.
abstract class MediaPickerService {
  Future<MediaPickResult> capturePhoto();
  Future<MediaPickResult> pickFromGallery();

  static MediaPickerService instance = DeviceMediaPickerService();

  @visibleForTesting
  static void resetToDefault() {
    instance = DeviceMediaPickerService();
  }
}

/// Device implementation backed by `image_picker` with permission handling.
class DeviceMediaPickerService implements MediaPickerService {
  DeviceMediaPickerService({ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<MediaPickResult> capturePhoto() =>
      _pick(ImageSource.camera, fromCamera: true);

  @override
  Future<MediaPickResult> pickFromGallery() =>
      _pick(ImageSource.gallery, fromCamera: false);

  Future<MediaPickResult> _pick(
    ImageSource source, {
    required bool fromCamera,
  }) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (file == null) {
        return const MediaPickResult(cancelled: true);
      }
      final bytes = await file.readAsBytes();
      final name = file.name.trim().isNotEmpty
          ? file.name
          : (fromCamera ? 'civic_capture.jpg' : 'civic_gallery.jpg');
      return MediaPickResult(
        photo: ReportPhoto(
          path: file.path,
          name: name,
          bytes: bytes,
          fromCamera: fromCamera,
        ),
      );
    } on PlatformException catch (error) {
      final code = error.code.toLowerCase();
      if (code.contains('camera_access_denied') ||
          code.contains('photo_access_denied') ||
          code.contains('permission')) {
        return MediaPickResult(
          permissionDenied: true,
          errorMessage: fromCamera
              ? 'Camera permission was denied. Please enable camera access in device settings to capture an issue photo.'
              : 'Photo library permission was denied. Please allow gallery access in device settings to upload a photo.',
        );
      }
      return MediaPickResult(
        errorMessage: error.message ??
            'Unable to access ${fromCamera ? 'camera' : 'photo gallery'}.',
      );
    } catch (_) {
      return const MediaPickResult(
        errorMessage:
            'Could not load the selected image. Please try another photo.',
      );
    }
  }
}
