import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';

/// The one HTTP client. `main()` overrides it when `API_BASE_URL` is set; in
/// demo mode nothing reads it.
final apiClientProvider = Provider<ApiClient>(
  (ref) => throw StateError(
    'ApiClient unavailable: start the app with '
    '--dart-define=API_BASE_URL=http://10.0.2.2:4000',
  ),
);
