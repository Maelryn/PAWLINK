import 'api_config.dart';

/// Turns a photo path from the API into something the app can load.
///
/// The seed data stores the web's mock photos as relative paths (`/mock/…`),
/// and the API serves them as-is. Absolute URLs are returned untouched; in
/// demo mode the path is left alone so it stays a bundled asset path.
String resolveMediaUrl(String path) {
  if (path.startsWith('http://') || path.startsWith('https://')) return path;
  if (!ApiConfig.enabled || !path.startsWith('/')) return path;
  final base = ApiConfig.baseUrl.replaceFirst(RegExp(r'/+$'), '');
  return '$base$path';
}

List<String> resolveMediaUrls(List<String> paths) =>
    [for (final path in paths) resolveMediaUrl(path)];
