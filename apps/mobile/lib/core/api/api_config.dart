/// Compile-time switch between the live API and the bundled demo data.
///
/// Nothing is enabled by default: with no `--dart-define`, every repository
/// stays the fake one, so the app keeps working offline (the demo mode the
/// README promises). Turn one feature on at a time:
///
/// ```bash
/// flutter run \
///   --dart-define=API_BASE_URL=http://10.0.2.2:4000 \
///   --dart-define=API_FEATURES=cases
/// ```
///
/// `10.0.2.2` is the host machine as seen from the Android emulator; on a real
/// phone use the computer's LAN address.
class ApiConfig {
  const ApiConfig._();

  /// Empty = demo mode.
  static const String baseUrl = String.fromEnvironment('API_BASE_URL');

  /// Comma list, e.g. `cases,adoptions`. Case-insensitive.
  static const String _features = String.fromEnvironment('API_FEATURES');

  static bool get enabled => baseUrl.trim().isNotEmpty;

  static Set<String> get features => {
    for (final raw in _features.split(','))
      if (raw.trim().isNotEmpty) raw.trim().toLowerCase(),
  };

  /// True when this part of the app talks to the API instead of the demo data.
  static bool on(ApiFeature feature) =>
      enabled && features.contains(feature.name);
}

/// Same names as the web client (`apps/web/lib/api/client.ts`).
enum ApiFeature {
  auth,
  cases,
  uploads,
  ai,
  adoptions,
  services,
  notifications,
  admin,
}
