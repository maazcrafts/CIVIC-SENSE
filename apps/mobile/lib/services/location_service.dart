import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../models/report_draft.dart';

/// Outcome of a current-location lookup using device location services.
class LocationLookupResult {
  const LocationLookupResult({
    this.location,
    this.permissionDenied = false,
    this.permanentlyDenied = false,
    this.serviceDisabled = false,
    this.errorMessage,
  });

  final ReportLocation? location;
  final bool permissionDenied;
  final bool permanentlyDenied;
  final bool serviceDisabled;
  final String? errorMessage;
}

/// Curated local civic landmarks & streets for map-free prototype search.
class SuggestedAddress {
  const SuggestedAddress({
    required this.address,
    required this.landmark,
    required this.latitude,
    required this.longitude,
  });

  final String address;
  final String landmark;
  final double latitude;
  final double longitude;

  ReportLocation toReportLocation({bool usedCurrentLocation = false}) {
    return ReportLocation(
      address: address,
      landmark: landmark,
      latitude: latitude,
      longitude: longitude,
      usedCurrentLocation: usedCurrentLocation,
    );
  }
}

/// Abstract location service for geolocation and offline prototype address lookup.
abstract class LocationService {
  Future<LocationLookupResult> getCurrentLocation();
  Future<bool> openLocationSettings();
  Future<bool> openAppSettings();
  List<SuggestedAddress> searchAddresses(String query);
  ReportLocation locationFromPinOffset({
    required double dxFraction,
    required double dyFraction,
  });

  static LocationService instance = DeviceLocationService();

  @visibleForTesting
  static void resetToDefault() {
    instance = DeviceLocationService();
  }
}

/// Device implementation backed by `geolocator` with full permission handling
/// and local address search so no paid map/geocoding API key is required.
class DeviceLocationService implements LocationService {
  static const List<SuggestedAddress> presetLocations = [
    SuggestedAddress(
      address: 'Sector 17, Vashi Main Road, Navi Mumbai',
      landmark: 'Near Central Bus Bay',
      latitude: 19.0760,
      longitude: 72.9986,
    ),
    SuggestedAddress(
      address: 'Palm Beach Service Lane, Nerul',
      landmark: 'Opposite Pedestrian Walkway',
      latitude: 19.0330,
      longitude: 73.0169,
    ),
    SuggestedAddress(
      address: 'Sector 9 Market Corner, Kharghar',
      landmark: 'Community Market Entrance',
      latitude: 19.0473,
      longitude: 73.0699,
    ),
    SuggestedAddress(
      address: 'Central Park North Gate, Sector 23',
      landmark: 'North Gate Stormwater Drain',
      latitude: 19.0542,
      longitude: 73.0734,
    ),
    SuggestedAddress(
      address: 'Civic Plaza Crossroad, Belapur',
      landmark: 'Municipal Administrative Square',
      latitude: 19.0185,
      longitude: 73.0389,
    ),
    SuggestedAddress(
      address: 'Station Road Footover Junction, Sanpada',
      landmark: 'East Commuter Plaza',
      latitude: 19.0652,
      longitude: 73.0112,
    ),
  ];

  @override
  Future<LocationLookupResult> getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationLookupResult(
          serviceDisabled: true,
          errorMessage:
              'Location services are turned off. Enable GPS or select an address manually below.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return const LocationLookupResult(
            permissionDenied: true,
            errorMessage:
                'Location permission was denied. Allow location access or pick a spot on the map.',
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return const LocationLookupResult(
          permissionDenied: true,
          permanentlyDenied: true,
          errorMessage:
              'Location permission is permanently denied. Open app settings to grant permission, or search your address manually.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );

      final nearest = _nearestPreset(position.latitude, position.longitude);
      return LocationLookupResult(
        location: ReportLocation(
          address: nearest.address,
          landmark: 'GPS verified (${nearest.landmark})',
          latitude: position.latitude,
          longitude: position.longitude,
          usedCurrentLocation: true,
        ),
      );
    } catch (_) {
      return const LocationLookupResult(
        errorMessage:
            'Could not determine your current GPS position. Please search or pin an address.',
      );
    }
  }

  SuggestedAddress _nearestPreset(double lat, double lng) {
    SuggestedAddress best = presetLocations.first;
    double bestDistance = double.infinity;
    for (final preset in presetLocations) {
      final dLat = preset.latitude - lat;
      final dLng = preset.longitude - lng;
      final dist = dLat * dLat + dLng * dLng;
      if (dist < bestDistance) {
        bestDistance = dist;
        best = preset;
      }
    }
    return best;
  }

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  @override
  List<SuggestedAddress> searchAddresses(String query) {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return presetLocations;
    return presetLocations
        .where(
          (item) =>
              item.address.toLowerCase().contains(trimmed) ||
              item.landmark.toLowerCase().contains(trimmed),
        )
        .toList();
  }

  @override
  ReportLocation locationFromPinOffset({
    required double dxFraction,
    required double dyFraction,
  }) {
    final clampedX = dxFraction.clamp(0.0, 1.0);
    final clampedY = dyFraction.clamp(0.0, 1.0);
    final lat = 19.0150 + (1.0 - clampedY) * 0.0650;
    final lng = 72.9950 + clampedX * 0.0800;
    final nearest = _nearestPreset(lat, lng);
    return ReportLocation(
      address: nearest.address,
      landmark: nearest.landmark,
      latitude: lat,
      longitude: lng,
    );
  }
}
