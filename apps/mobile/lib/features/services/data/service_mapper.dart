import '../../../core/api/api_media.dart';
import '../../adopt/data/adoption_models.dart' show GeoPoint, UserLite;
import 'service_models.dart';

/// Reads the API's `Service` / `Review` / `Booking` JSON
/// (`apps/backend/src/shared/types.ts`).
class ServiceMapper {
  const ServiceMapper._();

  static Service service(Map<String, dynamic> json) => Service(
    id: _string(json['id']) ?? '',
    type: _enum(ServiceType.values, json['type'], ServiceType.store),
    name: _string(json['name']) ?? '',
    location: _location(json['location']),
    phone: _string(json['phone']),
    openNow: _bool(json['openNow']),
    rating: _double(json['rating']) ?? 0,
    reviewCount: _int(json['reviewCount']) ?? 0,
    photo: switch (_string(json['photo'])) {
      final String photo => resolveMediaUrl(photo),
      null => null,
    },
    tags: _strings(json['tags']),
    description: _string(json['description']),
    hours: _string(json['hours']),
    ownerId: _string(json['ownerId']),
    verified: _bool(json['verified']) ?? false,
    pro: _bool(json['pro']) ?? false,
  );

  static Review review(Map<String, dynamic> json) => Review(
    id: _string(json['id']) ?? '',
    serviceId: _string(json['serviceId']) ?? '',
    author: _user(json['author']),
    rating: _int(json['rating']) ?? 0,
    text: _string(json['text']) ?? '',
    createdAt: _date(json['createdAt']) ?? DateTime.now(),
    reply: _string(json['reply']),
  );

  static Booking booking(Map<String, dynamic> json) => Booking(
    id: _string(json['id']) ?? '',
    serviceId: _string(json['serviceId']) ?? '',
    from: _user(json['from']),
    date: _string(json['date']) ?? '',
    time: _string(json['time']) ?? '',
    animal: _string(json['animal']) ?? '',
    reason: _string(json['reason']) ?? '',
    status: _enum(BookingStatus.values, json['status'], BookingStatus.sent),
    createdAt: _date(json['createdAt']) ?? DateTime.now(),
  );

  // ── primitives ────────────────────────────────────────────────────────────

  static GeoPoint _location(Object? raw) {
    final map = raw is Map ? Map<String, dynamic>.from(raw) : const {};
    return GeoPoint(
      lat: _double(map['lat']) ?? 0,
      lng: _double(map['lng']) ?? 0,
      address: _string(map['address']),
    );
  }

  static UserLite _user(Object? raw) {
    final map = raw is Map ? Map<String, dynamic>.from(raw) : const {};
    return UserLite(
      id: _string(map['id']) ?? '',
      name: _string(map['name']) ?? '',
      avatar: _string(map['avatar']) ?? '',
    );
  }

  static T _enum<T extends Enum>(List<T> values, Object? raw, T fallback) {
    final name = _string(raw)?.toLowerCase();
    if (name == null) return fallback;
    for (final value in values) {
      if (value.name.toLowerCase() == name) return value;
    }
    return fallback;
  }

  static String? _string(Object? raw) => raw is String ? raw : null;

  static bool? _bool(Object? raw) => raw is bool ? raw : null;

  static int? _int(Object? raw) => switch (raw) {
    final int value => value,
    final num value => value.toInt(),
    final String value => int.tryParse(value),
    _ => null,
  };

  static double? _double(Object? raw) => switch (raw) {
    final double value => value,
    final num value => value.toDouble(),
    final String value => double.tryParse(value),
    _ => null,
  };

  static DateTime? _date(Object? raw) =>
      raw is String ? DateTime.tryParse(raw)?.toLocal() : null;

  static List<String> _strings(Object? raw) => [
    for (final item in raw is List ? raw : const [])
      if (item is String) item,
  ];
}
