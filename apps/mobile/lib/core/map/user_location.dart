import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Why a position could not be had. Kept distinct so screens can react
/// properly (open the system settings when access is blocked, say the GPS
/// is off when the service is disabled…) instead of one vague "denied".
enum LocationFailure { serviceDisabled, denied, deniedForever, unavailable }

/// Outcome of a position lookup: a fix, or the reason there is none.
sealed class LocationResult {
  const LocationResult();
}

/// A position fix, with the precision the platform reported and whether it
/// was mocked (developer options); callers decide what counts as on-site.
final class LocationFound extends LocationResult {
  const LocationFound(this.point, {this.accuracyMeters, this.isMocked = false});

  final LatLng point;
  final double? accuracyMeters;
  final bool isMocked;
}

/// No fix: [failure] says why.
final class LocationFailed extends LocationResult {
  const LocationFailed(this.failure);

  final LocationFailure failure;
}

/// How fresh a cached (last-known) fix may be to stand in for a live one
/// after the precise attempt failed.
const Duration maxLastKnownAge = Duration(minutes: 5);

/// The user's position, or why it cannot be had: location services off,
/// permission refused (asked once per read, unless permanently refused),
/// or no fix within the time limits. Attempts, in order: a precise fix,
/// a fresh last-known fix, then a balanced-precision fix.
///
/// The platform calls are parameters so tests can drive every branch
/// without a device.
Future<LocationResult> resolveUserLocationDetailed({
  Future<bool> Function()? isLocationServiceEnabled,
  Future<LocationPermission> Function()? checkPermission,
  Future<LocationPermission> Function()? requestPermission,
  Future<Position> Function(LocationSettings settings)? getCurrentPosition,
  Future<Position?> Function()? getLastKnownPosition,
  DateTime Function()? now,
}) async {
  final serviceEnabled = isLocationServiceEnabled ?? Geolocator.isLocationServiceEnabled;
  final check = checkPermission ?? Geolocator.checkPermission;
  final request = requestPermission ?? Geolocator.requestPermission;
  final current = getCurrentPosition ?? Geolocator.getCurrentPosition;
  final lastKnown = getLastKnownPosition ?? Geolocator.getLastKnownPosition;
  final clock = now ?? DateTime.now;

  try {
    if (!await serviceEnabled()) {
      return const LocationFailed(LocationFailure.serviceDisabled);
    }

    var permission = await check();
    if (permission == LocationPermission.denied) {
      permission = await request();
    }
    if (permission == LocationPermission.denied) {
      return const LocationFailed(LocationFailure.denied);
    }
    if (permission == LocationPermission.deniedForever) {
      return const LocationFailed(LocationFailure.deniedForever);
    }

    // Precise first (10 s), then the freshest cached fix, then a quicker
    // balanced fix — indoors, the precise attempt may simply time out.
    // A "current" fix whose timestamp is old is the platform serving its
    // cache, not a fresh sample: keep it only as a last-resort candidate
    // (a refreshed report must not silently land where the user was
    // minutes ago, but a stale fix still beats none when the user simply
    // stood still and the platform saw no reason to produce a new one).
    Position? staleCandidate;
    try {
      final position = await current(
        const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      if (_isFresh(position, clock())) return _found(position);
      staleCandidate = position;
    } catch (_) {
      // Fall through to the cached / balanced attempts below.
    }

    try {
      final cached = await lastKnown();
      if (cached != null && !cached.timestamp.isBefore(clock().subtract(maxLastKnownAge))) {
        return _found(cached);
      }
    } catch (_) {
      // A broken cache must not block the balanced attempt.
    }

    try {
      final position = await current(
        const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );
      if (_isFresh(position, clock())) return _found(position);
      staleCandidate ??= position;
    } catch (_) {
      // Fall through to the stale candidate below.
    }

    if (staleCandidate != null) return _found(staleCandidate);
    return const LocationFailed(LocationFailure.unavailable);
  } catch (_) {
    // Unexpected platform failure: reported as unavailable, never thrown —
    // callers fall back to a default place.
    return const LocationFailed(LocationFailure.unavailable);
  }
}

/// A live fix should be seconds old, not minutes. 90 s absorbs clock skew
/// between the platform fix timestamp and [now].
bool _isFresh(Position position, DateTime now) =>
    !position.timestamp.isBefore(now.subtract(const Duration(seconds: 90)));

LocationFound _found(Position position) => LocationFound(
  LatLng(position.latitude, position.longitude),
  accuracyMeters: position.accuracy > 0 ? position.accuracy : null,
  isMocked: position.isMocked,
);

/// Back-compatible shortcut: the point when a fix exists, null otherwise.
Future<LatLng?> resolveUserLocation() async {
  final result = await resolveUserLocationDetailed();
  return switch (result) {
    LocationFound(:final point) => point,
    LocationFailed() => null,
  };
}

/// The detailed result, so the map can tell why there is no fix (GPS off,
/// refused forever…) instead of a bare null.
final userLocationProvider = FutureProvider<LocationResult>(
  (ref) => resolveUserLocationDetailed(),
);
