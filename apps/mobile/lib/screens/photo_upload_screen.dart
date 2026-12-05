import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../models/complaint_models.dart';
import '../models/report_draft.dart';
import '../services/media_picker_service.dart';
import '../widgets/civic_buttons.dart';
import '../widgets/civic_card.dart';
import '../widgets/report_step_indicator.dart';
import 'location_selection_screen.dart';

/// Result returned when PhotoUploadScreen is opened as a standalone picker step.
class PhotoSelectionOutcome {
  const PhotoSelectionOutcome({required this.photo});

  final ReportPhoto? photo;
}

/// Step 2 of the issue reporting flow: Capture or upload photo evidence.
class PhotoUploadScreen extends StatefulWidget {
  const PhotoUploadScreen({
    super.key,
    required this.draft,
    this.continueToLocation = false,
    this.onSubmissionComplete,
    this.onTrackComplaint,
  });

  final ReportDraft draft;
  final bool continueToLocation;
  final VoidCallback? onSubmissionComplete;
  final ValueChanged<ComplaintItem>? onTrackComplaint;

  @override
  State<PhotoUploadScreen> createState() => _PhotoUploadScreenState();
}

class _PhotoUploadScreenState extends State<PhotoUploadScreen> {
  ReportPhoto? _photo;
  bool _busy = false;
  String? _statusMessage;
  bool _permissionDenied = false;

  @override
  void initState() {
    super.initState();
    _photo = widget.draft.photo;
  }

  Future<void> _handleCapture() async {
    await _runPicker(() => MediaPickerService.instance.capturePhoto());
  }

  Future<void> _handleGallery() async {
    await _runPicker(() => MediaPickerService.instance.pickFromGallery());
  }

  Future<void> _runPicker(Future<MediaPickResult> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _statusMessage = null;
      _permissionDenied = false;
    });

    final result = await action();
    if (!mounted) return;

    setState(() {
      _busy = false;
      if (result.photo != null) {
        _photo = result.photo;
        widget.draft.photo = result.photo;
        widget.draft.visitedPhotoStep = true;
      } else if (result.permissionDenied) {
        _permissionDenied = true;
        _statusMessage = result.errorMessage;
      } else if (result.errorMessage != null) {
        _statusMessage = result.errorMessage;
      }
    });
  }

  void _removePhoto() {
    setState(() {
      _photo = null;
      _statusMessage = null;
      _permissionDenied = false;
    });
    widget.draft.photo = null;
  }

  Future<void> _usePhoto({bool allowWithoutPhoto = false}) async {
    if (_photo == null && !allowWithoutPhoto) return;
    widget.draft.photo = _photo;
    widget.draft.visitedPhotoStep = true;

    if (!widget.continueToLocation) {
      Navigator.of(context).pop(PhotoSelectionOutcome(photo: _photo));
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LocationSelectionScreen(
          draft: widget.draft,
          continueToReview: true,
          onSubmissionComplete: widget.onSubmissionComplete,
          onTrackComplaint: widget.onTrackComplaint,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto = _photo != null;

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Add Photograph'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () {
            widget.draft.photo = _photo;
            Navigator.of(context).pop(PhotoSelectionOutcome(photo: _photo));
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ReportStepIndicator(currentStep: 2),
              const SizedBox(height: 18),
              const Text(
                'Attach Visual Evidence',
                style: AppTextStyles.headline,
              ),
              const SizedBox(height: 4),
              const Text(
                'A clear photo helps municipal engineers assess the severity and dispatch the right crew.',
                style: AppTextStyles.subtitle,
              ),
              const SizedBox(height: 18),
              if (_statusMessage != null) ...[
                _PermissionOrErrorBanner(
                  message: _statusMessage!,
                  isPermissionDenied: _permissionDenied,
                ),
                const SizedBox(height: 16),
              ],
              _PhotoPreviewCard(
                photo: _photo,
                busy: _busy,
              ),
              const SizedBox(height: 16),
              if (!hasPhoto) ...[
                CivicPrimaryButton(
                  label: 'Capture Photo',
                  icon: Icons.camera_alt_outlined,
                  loading: _busy,
                  onPressed: _handleCapture,
                ),
                const SizedBox(height: 10),
                CivicSecondaryButton(
                  label: 'Upload from Gallery',
                  icon: Icons.photo_library_outlined,
                  onPressed: _busy ? null : _handleGallery,
                ),
              ] else ...[
                Row(
                  children: [
                    Expanded(
                      child: CivicSecondaryButton(
                        label: 'Retake Photo',
                        icon: Icons.refresh_rounded,
                        onPressed: _busy
                            ? null
                            : (_photo!.fromCamera
                                ? _handleCapture
                                : _handleGallery),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : _removePhoto,
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: Color(0xFFB42318),
                        ),
                        label: const Text(
                          'Remove Photo',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Color(0xFFB42318),
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          side: const BorderSide(color: Color(0xFFFECDCA)),
                          backgroundColor: const Color(0xFFFEF3F2),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusMd),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: CivicSecondaryButton(
                        label: 'Capture Photo',
                        icon: Icons.camera_alt_outlined,
                        onPressed: _busy ? null : _handleCapture,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: CivicSecondaryButton(
                        label: 'Upload from Gallery',
                        icon: Icons.photo_library_outlined,
                        onPressed: _busy ? null : _handleGallery,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 22),
              CivicPrimaryButton(
                label: 'Use Photo',
                icon: Icons.check_circle_outline_rounded,
                onPressed: hasPhoto && !_busy ? () => _usePhoto() : null,
              ),
              if (widget.continueToLocation) ...[
                const SizedBox(height: 10),
                Center(
                  child: TextButton(
                    onPressed: _busy
                        ? null
                        : () => _usePhoto(allowWithoutPhoto: true),
                    child: const Text('Skip photo and continue to location'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotoPreviewCard extends StatelessWidget {
  const _PhotoPreviewCard({
    required this.photo,
    required this.busy,
  });

  final ReportPhoto? photo;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return CivicCard(
      padding: const EdgeInsets.all(14),
      backgroundColor: AppColors.surfaceSoft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 210,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.lightBlueGrey,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: busy
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.teal),
                  )
                : photo == null
                    ? const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_a_photo_outlined,
                            size: 46,
                            color: AppColors.teal,
                          ),
                          SizedBox(height: 10),
                          Text(
                            'No photo selected yet',
                            style: AppTextStyles.cardTitle,
                          ),
                          SizedBox(height: 4),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 24),
                            child: Text(
                              'Capture a live photo or choose an existing image from your gallery.',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.caption,
                            ),
                          ),
                        ],
                      )
                    : photo!.bytes != null && photo!.bytes!.isNotEmpty
                        ? Image.memory(
                            photo!.bytes!,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                            errorBuilder: (_, __, ___) =>
                                _FallbackPhotoVisual(name: photo!.name),
                          )
                        : _FallbackPhotoVisual(name: photo!.name),
          ),
          if (photo != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.image_outlined,
                  size: 18,
                  color: AppColors.teal,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    photo!.name,
                    style: AppTextStyles.bodyMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.tealTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    photo!.fromCamera ? 'Camera' : 'Gallery',
                    style: const TextStyle(
                      color: AppColors.teal,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _FallbackPhotoVisual extends StatelessWidget {
  const _FallbackPhotoVisual({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.photo_camera_back_rounded,
          size: 46,
          color: AppColors.teal,
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.cardTitle,
          ),
        ),
      ],
    );
  }
}

class _PermissionOrErrorBanner extends StatelessWidget {
  const _PermissionOrErrorBanner({
    required this.message,
    required this.isPermissionDenied,
  });

  final String message;
  final bool isPermissionDenied;

  @override
  Widget build(BuildContext context) {
    return CivicCard(
      backgroundColor: AppColors.amberTint,
      borderColor: AppColors.amber.withValues(alpha: 0.45),
      showShadow: false,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isPermissionDenied
                ? Icons.lock_outline_rounded
                : Icons.info_outline_rounded,
            color: const Color(0xFFB37416),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPermissionDenied
                      ? 'Permission Required'
                      : 'Unable to Load Photo',
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  message,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.charcoal,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
