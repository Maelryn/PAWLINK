import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:pawlink/core/map/user_location.dart';

Position _pos(
  double lat,
  double lng, {
  required DateTime at,
  double accuracy = 12,
  bool isMocked = false,
}) => Position(
  latitude: lat,
  longitude: lng,
  timestamp: at,
  accuracy: accuracy,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
  isMocked: isMocked,
);

void main() {
  final now = DateTime(2026, 12, 12, 12);

  group('resolveUserLocationDetailed', () {
    test('location service off fails as serviceDisabled, permission untouched', () async {
      var asked = false;
      final result = await resolveUserLocationDetailed(
        isLocationServiceEnabled: () async => false,
        checkPermission: () async {
          asked = true;
          return LocationPermission.whileInUse;
        },
        now: () => now,
      );
      expect(result, isA<LocationFailed>());
      expect((result as LocationFailed).failure, LocationFailure.serviceDisabled);
      expect(asked, isFalse);
    });

    test('denied then refused again fails as denied', () async {
      var requests = 0;
      final result = await resolveUserLocationDetailed(
        isLocationServiceEnabled: () async => true,
        checkPermission: () async => LocationPermission.denied,
        requestPermission: () async {
          requests++;
          return LocationPermission.denied;
        },
        now: () => now,
      );
      expect((result as LocationFailed).failure, LocationFailure.denied);
      expect(requests, 1);
    });

    test('denied then deniedForever fails as deniedForever', () async {
      final result = await resolveUserLocationDetailed(
        isLocationServiceEnabled: () async => true,
        checkPermission: () async => LocationPermission.deniedForever,
        now: () => now,
      );
      expect((result as LocationFailed).failure, LocationFailure.deniedForever);
    });

    test('a precise fix carries point, accuracy and mock flag', () async {
      final result = await resolveUserLocationDetailed(
        isLocationServiceEnabled: () async => true,
        checkPermission: () async => LocationPermission.whileInUse,
        getCurrentPosition: (settings) async =>
            _pos(36.7, 3.1, at: now, accuracy: 25, isMocked: true),
        now: () => now,
      );
      final found = result as LocationFound;
      expect(found.point.latitude, 36.7);
      expect(found.point.longitude, 3.1);
      expect(found.accuracyMeters, 25);
      expect(found.isMocked, isTrue);
    });

    test('precise fix timing out falls back to a fresh last-known position', () async {
      var lowAttempts = 0;
      final result = await resolveUserLocationDetailed(
        isLocationServiceEnabled: () async => true,
        checkPermission: () async => LocationPermission.whileInUse,
        getCurrentPosition: (settings) async {
          if (settings.accuracy == LocationAccuracy.high) {
            throw TimeoutException('too slow');
          }
          lowAttempts++;
          return _pos(0, 0, at: now);
        },
        getLastKnownPosition: () async => _pos(36.82, 3.06, at: now.subtract(const Duration(minutes: 2))),
        now: () => now,
      );
      final found = result as LocationFound;
      expect(found.point.latitude, 36.82);
      expect(lowAttempts, 0, reason: 'fresh last-known wins over a second fix attempt');
    });

    test('stale last-known is skipped; the balanced fix is used', () async {
      final result = await resolveUserLocationDetailed(
        isLocationServiceEnabled: () async => true,
        checkPermission: () async => LocationPermission.whileInUse,
        getCurrentPosition: (settings) async {
          if (settings.accuracy == LocationAccuracy.high) {
            throw TimeoutException('too slow');
          }
          return _pos(36.75, 3.05, at: now);
        },
        getLastKnownPosition: () async => _pos(36.82, 3.06, at: now.subtract(const Duration(hours: 2))),
        now: () => now,
      );
      final found = result as LocationFound;
      expect(found.point.latitude, 36.75);
    });

    test('a stale precise fix is rejected in favour of the fresh last-known', () async {
      final result = await resolveUserLocationDetailed(
        isLocationServiceEnabled: () async => true,
        checkPermission: () async => LocationPermission.whileInUse,
        getCurrentPosition: (settings) async =>
            _pos(36.82, 3.06, at: now.subtract(const Duration(minutes: 10))),
        getLastKnownPosition: () async => _pos(48.85, 2.35, at: now),
        now: () => now,
      );
      final found = result as LocationFound;
      expect(found.point.latitude, 48.85);
    });

    test('a stale fix is still accepted as a last resort (standing still)', () async {
      final result = await resolveUserLocationDetailed(
        isLocationServiceEnabled: () async => true,
        checkPermission: () async => LocationPermission.whileInUse,
        getCurrentPosition: (settings) async {
          if (settings.accuracy == LocationAccuracy.high) {
            throw TimeoutException('too slow');
          }
          return _pos(36.82, 3.06, at: now.subtract(const Duration(minutes: 10)));
        },
        getLastKnownPosition: () async => null,
        now: () => now,
      );
      final found = result as LocationFound;
      expect(found.point.latitude, 36.82);
    });

    test('when every fix is stale, the first stale fix is the last resort', () async {
      final result = await resolveUserLocationDetailed(
        isLocationServiceEnabled: () async => true,
        checkPermission: () async => LocationPermission.whileInUse,
        getCurrentPosition: (settings) async =>
            settings.accuracy == LocationAccuracy.high
            ? _pos(36.82, 3.06, at: now.subtract(const Duration(minutes: 10)))
            : _pos(36.75, 3.05, at: now.subtract(const Duration(minutes: 9))),
        getLastKnownPosition: () async => null,
        now: () => now,
      );
      final found = result as LocationFound;
      expect(found.point.latitude, 36.82);
    });

    test('every attempt failing is unavailable, not denied', () async {
      final result = await resolveUserLocationDetailed(
        isLocationServiceEnabled: () async => true,
        checkPermission: () async => LocationPermission.always,
        getCurrentPosition: (settings) async => throw TimeoutException('no fix'),
        getLastKnownPosition: () async => null,
        now: () => now,
      );
      expect((result as LocationFailed).failure, LocationFailure.unavailable);
    });
  });
}
