import '../../../core/api/api_media.dart';
import 'adoption_models.dart';

/// Reads the API's `AdoptionProfile` / `AdoptionRequest` JSON
/// (`apps/backend/src/shared/types.ts`). Enums are matched leniently: an
/// unknown value falls back instead of taking the whole list down.
class AdoptionMapper {
  const AdoptionMapper._();

  static AdoptionProfile profile(Map<String, dynamic> json) {
    final photos = resolveMediaUrls(_strings(json['photos']));
    return AdoptionProfile(
      id: _string(json['id']) ?? '',
      name: _string(json['name']) ?? '',
      species: _enum(Species.values, json['species'], Species.other),
      breed: _string(json['breed']),
      sex: _enum(AnimalSex.values, json['sex'], AnimalSex.male),
      ageMonths: _int(json['ageMonths']) ?? 0,
      // The model asserts at most three photos; the API enforces it too, but a
      // malformed row must not crash the list.
      photos:
          photos.length > maxAdoptionPhotos
              ? photos.take(maxAdoptionPhotos).toList()
              : photos,
      healthStatus: _string(json['healthStatus']) ?? '',
      vaccinations: [
        for (final raw in _list(json['vaccinations']))
          if (raw is Map) _vaccination(Map<String, dynamic>.from(raw)),
      ],
      medicalHistory: [
        for (final raw in _list(json['medicalHistory']))
          if (raw is Map) _medical(Map<String, dynamic>.from(raw)),
      ],
      behavior: _strings(json['behavior']),
      careNeeds: _strings(json['careNeeds']),
      story: _string(json['story']) ?? '',
      shelter: _shelter(json['shelter']),
      ownerId: _string(json['ownerId']) ?? '',
      ownerPhone: _string(json['ownerPhone']),
      location: _location(json['location']),
      status: _enum(
        AdoptionStatus.values,
        json['status'],
        AdoptionStatus.approved,
      ),
      createdAt: _date(json['createdAt']) ?? DateTime.now(),
      pendingEdit:
          json['pendingEdit'] is Map
              ? _edit(Map<String, dynamic>.from(json['pendingEdit'] as Map))
              : null,
    );
  }

  static AdoptionRequest request(Map<String, dynamic> json) => AdoptionRequest(
    id: _string(json['id']) ?? '',
    adoptionId: _string(json['adoptionId']) ?? '',
    from: _user(json['from']),
    fromPhone: _string(json['fromPhone']),
    message: _string(json['message']) ?? '',
    housing: _enum(HousingType.values, json['housing'], HousingType.apartment),
    experience: _bool(json['experience']) ?? false,
    status: _enum(RequestStatus.values, json['status'], RequestStatus.sent),
    createdAt: _date(json['createdAt']) ?? DateTime.now(),
  );

  // ── nested objects ────────────────────────────────────────────────────────

  static Vaccination _vaccination(Map<String, dynamic> json) => Vaccination(
    name: _string(json['name']) ?? '',
    date: _date(json['date']) ?? DateTime.now(),
  );

  static MedicalEntry _medical(Map<String, dynamic> json) => MedicalEntry(
    date: _date(json['date']) ?? DateTime.now(),
    note: _string(json['note']) ?? '',
  );

  static ShelterRef _shelter(Object? raw) {
    final map = _asMap(raw);
    return ShelterRef(
      id: _string(map['id']) ?? '',
      name: _string(map['name']) ?? '',
    );
  }

  static GeoPoint _location(Object? raw) {
    final map = _asMap(raw);
    return GeoPoint(
      lat: _double(map['lat']) ?? 0,
      lng: _double(map['lng']) ?? 0,
      address: _string(map['address']),
    );
  }

  static UserLite _user(Object? raw) {
    final map = _asMap(raw);
    return UserLite(
      id: _string(map['id']) ?? '',
      name: _string(map['name']) ?? '',
      avatar: _string(map['avatar']) ?? '',
    );
  }

  static AdoptionEdit _edit(Map<String, dynamic> json) => AdoptionEdit(
    at: _date(json['at']) ?? DateTime.now(),
    name: _string(json['name']),
    species: _nullableEnum(Species.values, json['species']),
    breed: _string(json['breed']),
    sex: _nullableEnum(AnimalSex.values, json['sex']),
    ageMonths: _int(json['ageMonths']),
    photos: json['photos'] is List ? _strings(json['photos']) : null,
    healthStatus: _string(json['healthStatus']),
    vaccinations:
        json['vaccinations'] is List
            ? [
              for (final raw in _list(json['vaccinations']))
                if (raw is Map) _vaccination(Map<String, dynamic>.from(raw)),
            ]
            : null,
    medicalHistory:
        json['medicalHistory'] is List
            ? [
              for (final raw in _list(json['medicalHistory']))
                if (raw is Map) _medical(Map<String, dynamic>.from(raw)),
            ]
            : null,
    behavior: json['behavior'] is List ? _strings(json['behavior']) : null,
    careNeeds: json['careNeeds'] is List ? _strings(json['careNeeds']) : null,
    story: _string(json['story']),
    ownerPhone: _string(json['ownerPhone']),
    location: json['location'] is Map ? _location(json['location']) : null,
  );

  // ── primitives ────────────────────────────────────────────────────────────

  static Map<String, dynamic> _asMap(Object? raw) =>
      raw is Map ? Map<String, dynamic>.from(raw) : const {};

  static T _enum<T extends Enum>(List<T> values, Object? raw, T fallback) =>
      _nullableEnum(values, raw) ?? fallback;

  static T? _nullableEnum<T extends Enum>(List<T> values, Object? raw) {
    final name = _string(raw)?.toLowerCase();
    if (name == null) return null;
    for (final value in values) {
      if (value.name.toLowerCase() == name) return value;
    }
    return null;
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

  static List<Object?> _list(Object? raw) => raw is List ? raw : const [];

  static List<String> _strings(Object? raw) => [
    for (final item in _list(raw))
      if (item is String) item,
  ];
}
