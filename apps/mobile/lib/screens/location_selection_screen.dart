import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../models/complaint_models.dart';
import '../models/report_draft.dart';
import '../services/location_service.dart';
import '../widgets/civic_buttons.dart';
import '../widgets/civic_card.dart';
import '../widgets/report_step_indicator.dart';
import 'ai_review_screen.dart';

/// Step 3 of the reporting flow: interactive map-style placeholder, current GPS
/// lookup with permission handling, and local address search.
class LocationSelectionScreen extends StatefulWidget {
  const LocationSelectionScreen({
    super.key,
    required this.draft,
    this.continueToReview = false,
    this.onSubmissionComplete,
    this.onTrackComplaint,
  });

  final ReportDraft draft;
  final bool continueToReview;
  final VoidCallback? onSubmissionComplete;
  final ValueChanged<ComplaintItem>? onTrackComplaint;

  @override
  State<LocationSelectionScreen> createState() =>
      _LocationSelectionScreenState();
}

class _LocationSelectionScreenState extends State<LocationSelectionScreen> {
  final TextEditingController _searchController = TextEditingController();

  late ReportLocation _selectedLocation;
  double _pinX = 0.5;
  double _pinY = 0.48;
  bool _locating = false;
  String? _errorMessage;
  bool _permanentlyDenied = false;
  bool _serviceDisabled = false;
  List<SuggestedAddress> _suggestions = const [];

  @override
  void initState() {
    super.initState();
    _selectedLocation = widget.draft.location ??
        DeviceLocationService.presetLocations.first.toReportLocation();
    _suggestions = LocationService.instance.searchAddresses('');
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() {
      _suggestions = LocationService.instance.searchAddresses(value);
      _errorMessage = null;
    });
  }

  void _applyCustomSearchAddress() {
    final custom = _searchController.text.trim();
    if (custom.isEmpty) return;
    setState(() {
      _selectedLocation = ReportLocation(
        address: custom,
        landmark: 'Entered address',
        latitude: _selectedLocation.latitude,
        longitude: _selectedLocation.longitude,
      );
      _errorMessage = null;
    });
    FocusScope.of(context).unfocus();
  }

  void _selectSuggestedAddress(SuggestedAddress item, int index) {
    setState(() {
      _selectedLocation = item.toReportLocation();
      _pinX = (0.25 + (index % 3) * 0.25).clamp(0.15, 0.85);
      _pinY = (0.28 + (index ~/ 3) * 0.36).clamp(0.18, 0.82);
      _errorMessage = null;
      _permanentlyDenied = false;
      _serviceDisabled = false;
    });
    FocusScope.of(context).unfocus();
  }

  void _onMapTap(TapDownDetails details, BoxConstraints constraints) {
    final dx = (details.localPosition.dx / constraints.maxWidth).clamp(0.08, 0.92);
    final dy =
        (details.localPosition.dy / constraints.maxHeight).clamp(0.10, 0.86);
    final mapped = LocationService.instance.locationFromPinOffset(
      dxFraction: dx,
      dyFraction: dy,
    );
    setState(() {
      _pinX = dx;
      _pinY = dy;
      _selectedLocation = mapped;
      _errorMessage = null;
    });
  }

  Future<void> _useCurrentLocation() async {
    if (_locating) return;
    setState(() {
      _locating = true;
      _errorMessage = null;
      _permanentlyDenied = false;
      _serviceDisabled = false;
    });

    final result = await LocationService.instance.getCurrentLocation();
    if (!mounted) return;

    setState(() {
      _locating = false;
      if (result.location != null) {
        _selectedLocation = result.location!;
        _pinX = 0.5;
        _pinY = 0.48;
      } else {
        _errorMessage = result.errorMessage;
        _permanentlyDenied = result.permanentlyDenied;
        _serviceDisabled = result.serviceDisabled;
      }
    });
  }

  Future<void> _confirmLocation() async {
    widget.draft.location = _selectedLocation;
    if (!widget.continueToReview) {
      Navigator.of(context).pop(_selectedLocation);
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AiReviewScreen(
          draft: widget.draft,
          onSubmissionComplete: widget.onSubmissionComplete,
          onTrackComplaint: widget.onTrackComplaint,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Select Location'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () {
            widget.draft.location = _selectedLocation;
            Navigator.of(context).pop();
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ReportStepIndicator(currentStep: 3),
              const SizedBox(height: 18),
              const Text(
                'Pin Issue Location',
                style: AppTextStyles.headline,
              ),
              const SizedBox(height: 4),
              const Text(
                'Tap on the city map preview, use GPS, or search an address to mark where the issue is located.',
                style: AppTextStyles.subtitle,
              ),
              const SizedBox(height: 16),
              _SearchAddressField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                onSubmitCustom: _applyCustomSearchAddress,
              ),
              const SizedBox(height: 12),
              _InteractivePlaceholderMap(
                pinX: _pinX,
                pinY: _pinY,
                onTapDown: _onMapTap,
              ),
              const SizedBox(height: 12),
              CivicSecondaryButton(
                label: _locating
                    ? 'Fetching Current Location...'
                    : 'Use Current Location',
                icon: Icons.my_location_rounded,
                onPressed: _locating ? null : _useCurrentLocation,
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                _LocationErrorBanner(
                  message: _errorMessage!,
                  showLocationSettings: _serviceDisabled,
                  showAppSettings: _permanentlyDenied,
                  onOpenLocationSettings: () =>
                      LocationService.instance.openLocationSettings(),
                  onOpenAppSettings: () =>
                      LocationService.instance.openAppSettings(),
                ),
              ],
              const SizedBox(height: 16),
              _SelectedAddressCard(location: _selectedLocation),
              const SizedBox(height: 16),
              const Text(
                'Nearby Landmarks & Addresses',
                style: AppTextStyles.sectionTitle,
              ),
              const SizedBox(height: 10),
              if (_suggestions.isEmpty)
                CivicCard(
                  backgroundColor: AppColors.surfaceSoft,
                  showShadow: false,
                  child: Row(
                    children: [
                      const Icon(
                        Icons.search_off_rounded,
                        color: AppColors.secondaryGrey,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'No preset matches. Tap the check icon or press enter to use "${_searchController.text.trim()}" as your custom address.',
                          style: AppTextStyles.caption,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...List.generate(_suggestions.length.clamp(0, 4), (index) {
                  final item = _suggestions[index];
                  final isSelected = _selectedLocation.address == item.address;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: CivicCard(
                      onTap: () => _selectSuggestedAddress(item, index),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      backgroundColor: isSelected
                          ? AppColors.tealTint
                          : AppColors.white,
                      borderColor: isSelected
                          ? AppColors.teal
                          : AppColors.border,
                      showShadow: false,
                      child: Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 20,
                            color: isSelected
                                ? AppColors.teal
                                : AppColors.secondaryGrey,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.address,
                                  style: AppTextStyles.bodyMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.landmark,
                                  style: AppTextStyles.caption,
                                ),
                              ],
                            ),
                          ),
                          if (isSelected)
                            const Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.teal,
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 18),
              CivicPrimaryButton(
                label: 'Confirm Location',
                icon: Icons.check_rounded,
                onPressed: _confirmLocation,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchAddressField extends StatelessWidget {
  const _SearchAddressField({
    required this.controller,
    required this.onChanged,
    required this.onSubmitCustom,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitCustom;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      onSubmitted: (_) => onSubmitCustom(),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search address, sector, or landmark...',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: IconButton(
          tooltip: 'Use entered address',
          icon: const Icon(Icons.check_circle_outline_rounded,
              color: AppColors.teal),
          onPressed: onSubmitCustom,
        ),
      ),
    );
  }
}

class _InteractivePlaceholderMap extends StatelessWidget {
  const _InteractivePlaceholderMap({
    required this.pinX,
    required this.pinY,
    required this.onTapDown,
  });

  final double pinX;
  final double pinY;
  final void Function(TapDownDetails, BoxConstraints) onTapDown;

  @override
  Widget build(BuildContext context) {
    return CivicCard(
      padding: EdgeInsets.zero,
      borderRadius: AppSpacing.radiusLg,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: SizedBox(
          height: 210,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final pinLeft = (constraints.maxWidth * pinX) - 20;
              final pinTop = (constraints.maxHeight * pinY) - 38;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) => onTapDown(details, constraints),
                child: Stack(
                  children: [
                    CustomPaint(
                      size: Size(constraints.maxWidth, constraints.maxHeight),
                      painter: _CityMapPlaceholderPainter(),
                    ),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.white.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.touch_app_outlined,
                              size: 14,
                              color: AppColors.teal,
                            ),
                            SizedBox(width: 5),
                            Text(
                              'Tap map to move pin',
                              style: TextStyle(
                                color: AppColors.navy,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      left: pinLeft,
                      top: pinTop,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.teal,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.white,
                                width: 2.5,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: AppColors.shadow,
                                  blurRadius: 10,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.location_on_rounded,
                              color: AppColors.white,
                              size: 22,
                            ),
                          ),
                          Container(
                            width: 8,
                            height: 4,
                            decoration: BoxDecoration(
                              color: AppColors.navy.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CityMapPlaceholderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = const Color(0xFFEAF2F3);
    canvas.drawRect(Offset.zero & size, bgPaint);

    final blockPaint = Paint()..color = const Color(0xFFF6FAFB);
    final parkPaint = Paint()..color = const Color(0xFFD9EFEA);
    final minorRoadPaint = Paint()
      ..color = AppColors.white
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke;
    final majorRoadPaint = Paint()
      ..color = AppColors.white
      ..strokeWidth = 11
      ..style = PaintingStyle.stroke;
    final accentRoutePaint = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.16)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    // Urban blocks and green zones
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.06, size.height * 0.12, size.width * 0.22,
            size.height * 0.28),
        const Radius.circular(8),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.36, size.height * 0.14, size.width * 0.25,
            size.height * 0.24),
        const Radius.circular(8),
      ),
      blockPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.68, size.height * 0.56, size.width * 0.24,
            size.height * 0.30),
        const Radius.circular(8),
      ),
      parkPaint,
    );

    // Minor street grid
    for (final y in [0.22, 0.52, 0.78]) {
      canvas.drawLine(
        Offset(0, size.height * y),
        Offset(size.width, size.height * y),
        minorRoadPaint,
      );
    }
    for (final x in [0.20, 0.50, 0.78]) {
      canvas.drawLine(
        Offset(size.width * x, 0),
        Offset(size.width * x, size.height),
        minorRoadPaint,
      );
    }

    // Major diagonal avenue + roundabout
    canvas.drawLine(
      Offset(0, size.height * 0.65),
      Offset(size.width, size.height * 0.34),
      majorRoadPaint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.65),
      Offset(size.width, size.height * 0.34),
      accentRoutePaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.50, size.height * 0.50),
      18,
      Paint()..color = AppColors.white,
    );
    canvas.drawCircle(
      Offset(size.width * 0.50, size.height * 0.50),
      9,
      parkPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SelectedAddressCard extends StatelessWidget {
  const _SelectedAddressCard({required this.location});

  final ReportLocation location;

  @override
  Widget build(BuildContext context) {
    return CivicCard(
      backgroundColor: AppColors.lightBlueGrey,
      borderColor: AppColors.teal.withValues(alpha: 0.25),
      showShadow: false,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.place_rounded,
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
                  children: [
                    const Text(
                      'Selected Address',
                      style: AppTextStyles.caption,
                    ),
                    const Spacer(),
                    Text(
                      location.formattedCoordinates,
                      style: const TextStyle(
                        color: AppColors.teal,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(location.address, style: AppTextStyles.cardTitle),
                if (location.landmark != null &&
                    location.landmark!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(location.landmark!, style: AppTextStyles.caption),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationErrorBanner extends StatelessWidget {
  const _LocationErrorBanner({
    required this.message,
    required this.showLocationSettings,
    required this.showAppSettings,
    required this.onOpenLocationSettings,
    required this.onOpenAppSettings,
  });

  final String message;
  final bool showLocationSettings;
  final bool showAppSettings;
  final VoidCallback onOpenLocationSettings;
  final VoidCallback onOpenAppSettings;

  @override
  Widget build(BuildContext context) {
    return CivicCard(
      backgroundColor: AppColors.amberTint,
      borderColor: AppColors.amber.withValues(alpha: 0.45),
      showShadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.location_off_outlined,
                color: Color(0xFFB37416),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.charcoal,
                  ),
                ),
              ),
            ],
          ),
          if (showLocationSettings || showAppSettings) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: showAppSettings
                    ? onOpenAppSettings
                    : onOpenLocationSettings,
                child: Text(
                  showAppSettings
                      ? 'Open App Settings'
                      : 'Open Location Settings',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
