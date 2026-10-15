import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocationService {
  LocationService._internal();

  static final LocationService _instance =
      LocationService._internal();

  factory LocationService() {
    return _instance;
  }

  // --------------------------------------------------
  // Location Stream
  // --------------------------------------------------

  StreamSubscription<Position>? _positionSubscription;

  bool _isRunning = false;

  bool get isRunning => _isRunning;

  Position? _lastPosition;

  Position? get lastPosition => _lastPosition;

  // --------------------------------------------------
  // SharedPreferences Key
  // --------------------------------------------------

  static const String _locationEnabledKey =
      'location_enabled';

  // --------------------------------------------------
  // Request Location Permission
  // --------------------------------------------------

  Future<bool> requestPermission() async {
    // Check whether device location service is enabled.
    final serviceEnabled =
        await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      debugPrint(
        '❌ Location service is disabled.',
      );

      return false;
    }

    // Check permission.
    LocationPermission permission =
        await Geolocator.checkPermission();

    // User has not selected permission yet.
    if (permission == LocationPermission.denied) {
      permission =
          await Geolocator.requestPermission();
    }

    // Permission denied.
    if (permission == LocationPermission.denied) {
      debugPrint(
        '❌ Location permission denied.',
      );

      return false;
    }

    // Permission permanently denied.
    if (permission ==
        LocationPermission.deniedForever) {
      debugPrint(
        '❌ Location permission permanently denied.',
      );

      return false;
    }

    debugPrint(
      '📍 Location permission: $permission',
    );

    return true;
  }

  // --------------------------------------------------
  // SharedPreferences
  // --------------------------------------------------

  /// Get the location switch state saved previously.
  Future<bool> getSavedLocationEnabled() async {
    final prefs =
        await SharedPreferences.getInstance();

    return prefs.getBool(
          _locationEnabledKey,
        ) ??
        false;
  }

  /// Save the location switch state.
  Future<void> _saveLocationEnabled(
    bool enabled,
  ) async {
    final prefs =
        await SharedPreferences.getInstance();

    await prefs.setBool(
      _locationEnabledKey,
      enabled,
    );
  }

  // --------------------------------------------------
  // Start Location Updates
  // --------------------------------------------------

  Future<bool> startLocationUpdates() async {
    debugPrint(
      '📍 Starting LocationService...',
    );

    // Request permission first.
    final hasPermission =
        await requestPermission();

    if (!hasPermission) {
      debugPrint(
        '❌ Cannot start location: permission unavailable.',
      );

      return false;
    }

    try {
      // Cancel previous stream if it exists.
      await _positionSubscription?.cancel();

      _positionSubscription = null;

      // Create platform-specific settings.
      final locationSettings =
          _createLocationSettings();

      // Start location stream.
      _positionSubscription =
          Geolocator.getPositionStream(
        locationSettings: locationSettings,
      ).listen(
        (Position position) {
          _lastPosition = position;

          debugPrint(
            '📍 Location updated: '
            '${position.latitude}, '
            '${position.longitude}',
          );

        },
        onError: (error) {
          debugPrint(
            '❌ Location stream error: $error',
          );

          _isRunning = false;
        },
        cancelOnError: false,
      );

      // Mark service as running.
      _isRunning = true;

      // Remember that user enabled location.
      await _saveLocationEnabled(true);

      debugPrint(
        '✅ LocationService started.',
      );

      return true;
    } catch (e) {
      debugPrint(
        '❌ Failed to start LocationService: $e',
      );

      _isRunning = false;

      return false;
    }
  }

  // --------------------------------------------------
  // Location Settings
  // --------------------------------------------------

  LocationSettings _createLocationSettings() {
    // ------------------------------------------------
    // iOS
    // ------------------------------------------------

    if (defaultTargetPlatform ==
        TargetPlatform.iOS) {
      return AppleSettings(
        accuracy: LocationAccuracy.low,

        // Update when user moves 1000 meters.
        distanceFilter: 1000,

        activityType:
            ActivityType.automotiveNavigation,

        // Continue receiving location updates.
        pauseLocationUpdatesAutomatically: false,

        // Do not show blue background location bar.
        showBackgroundLocationIndicator: false,

        // Allow background location updates.
        allowBackgroundLocationUpdates: true,
      );
    }

    // ------------------------------------------------
    // Android
    // ------------------------------------------------

    if (defaultTargetPlatform ==
        TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.high,

        // Update after approximately 10 meters.
        distanceFilter: 10,

        // Request updates approximately every 10 seconds.
        intervalDuration:
            Duration(seconds: 10),

        // Android foreground location notification.
        foregroundNotificationConfig:
            ForegroundNotificationConfig(
          notificationTitle:
              'APUMart Location Service',
          notificationText:
              'APUMart is using your location in the background.',
          enableWakeLock: true,
        ),
      );
    }

    // ------------------------------------------------
    // Other platforms
    // ------------------------------------------------

    return const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10,
    );
  }

  // --------------------------------------------------
  // Stop Location Updates
  // --------------------------------------------------

  Future<void> stopLocationUpdates() async {
    debugPrint(
      '🛑 Stopping LocationService...',
    );

    await _positionSubscription?.cancel();

    _positionSubscription = null;

    _isRunning = false;

    // Remember that user disabled location.
    await _saveLocationEnabled(false);

    debugPrint(
      '🛑 LocationService stopped.',
    );
  }

  // --------------------------------------------------
  // Restore Location State
  // --------------------------------------------------

  /// Restore location when the app is opened again.
  ///
  /// Returns true if location was successfully restored.
  Future<bool> restoreLocation() async {
    final wasEnabled =
        await getSavedLocationEnabled();

    debugPrint(
      '💾 Saved location state: $wasEnabled',
    );

    if (!wasEnabled) {
      _isRunning = false;

      return false;
    }

    debugPrint(
      '🔄 Previous location state was ON.',
    );

    final started =
        await startLocationUpdates();

    if (started) {
      debugPrint(
        '✅ Location restored successfully.',
      );
    } else {
      debugPrint(
        '❌ Failed to restore location.',
      );
    }

    return started;
  }

  // --------------------------------------------------
  // Get Current Location Once
  // --------------------------------------------------

  Future<Position?> getCurrentLocation() async {
    final hasPermission =
        await requestPermission();

    if (!hasPermission) {
      return null;
    }

    try {
      final position =
          await Geolocator.getCurrentPosition(
        locationSettings:
            _createLocationSettings(),
      );

      _lastPosition = position;

      debugPrint(
        '📍 Current location: '
        '${position.latitude}, '
        '${position.longitude}',
      );

      return position;
    } catch (e) {
      debugPrint(
        '❌ Failed to get current location: $e',
      );

      return null;
    }
  }

  // --------------------------------------------------
  // Clear Saved Location State
  // --------------------------------------------------

  Future<void> clearSavedLocationState() async {
    final prefs =
        await SharedPreferences.getInstance();

    await prefs.remove(
      _locationEnabledKey,
    );

    debugPrint(
      '🗑️ Saved location state cleared.',
    );
  }
}