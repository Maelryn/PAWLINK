/// A rectangular part of the map, in degrees. Kept out of the data layer so the
/// repositories never depend on the map widget's own bounds type.
class GeoBounds {
  const GeoBounds({
    required this.minLat,
    required this.minLng,
    required this.maxLat,
    required this.maxLng,
  });

  final double minLat;
  final double minLng;
  final double maxLat;
  final double maxLng;

  /// Whole country, used before the map has told us where it is.
  static const algeria = GeoBounds(
    minLat: 18.9,
    minLng: -8.7,
    maxLat: 37.1,
    maxLng: 12.0,
  );

  /// The API's `bbox` query, in its order: `minLng,minLat,maxLng,maxLat`.
  String get bbox => '$minLng,$minLat,$maxLng,$maxLat';

  bool contains(double lat, double lng) =>
      lat >= minLat && lat <= maxLat && lng >= minLng && lng <= maxLng;

  @override
  String toString() => 'GeoBounds($bbox)';
}
