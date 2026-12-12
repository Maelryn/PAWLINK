import '../../../core/api/api_media.dart';
import '../../adopt/data/adoption_models.dart' show GeoPoint, Species, UserLite;
import '../../services/data/service_models.dart' show ServiceType;
import 'case_models.dart';
import '../../../core/i18n/app_strings.dart';
import '../../../core/i18n/demo_texts.dart';
import '../../../core/i18n/locale_provider.dart';

/// Reads the API's `Case` JSON, field for field with
/// `apps/backend/src/shared/types.ts`. Every enum is matched leniently: an
/// unknown value falls back instead of crashing the whole list.
class CaseMapper {
  const CaseMapper._();

  static Case fromJson(Map<String, dynamic> json, {AppStrings? strings}) {
    final now = DateTime.now();
    final s = strings ?? stringsForLocale(AppLocale.fr);
    final (title, description) = demoCaseText(
      s,
      _string(json['title']) ?? '',
      _string(json['description']) ?? '',
    );
    return Case(
      id: _string(json['id']) ?? '',
      title: title,
      species: _enum(Species.values, json['species'], Species.other),
      category:
          _string(json['category']) == 'livestock'
              ? CaseCategory.livestock
              : CaseCategory.companion,
      count: _int(json['count']),
      status: _status(json['status']),
      triage: _enum(Triage.values, json['triage'], Triage.monitoring),
      location: _location(json['location']),
      photos: resolveMediaUrls(_strings(json['photos'])),
      description: description,
      conditionTags: _strings(json['conditionTags']),
      reporter: _user(json['reporter']),
      ai: _mapOrNull(json['ai'], _analysis),
      emergencyZoneId: _string(json['emergencyZoneId']),
      reporterOnSite: _bool(json['reporterOnSite']),
      trust: _mapOrNull(json['trust'], _trust),
      moderation: _moderation(json['moderation']),
      helpers: [
        for (final raw in _list(json['helpers']))
          if (raw is Map) _helper(Map<String, dynamic>.from(raw)),
      ],
      nextHelp: _mapOrNull(json['nextHelp'], _nextHelp),
      answers: _answers(json['answers']),
      createdAt: _date(json['createdAt']) ?? now,
      updatedAt: _date(json['updatedAt']) ?? now,
      pendingEdit: _mapOrNull(json['pendingEdit'], _edit),
    );
  }

  // ── nested objects ────────────────────────────────────────────────────────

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

  static Trust _trust(Map<String, dynamic> map) => Trust(
    level: _enum(TrustLevel.values, map['level'], TrustLevel.unverified),
    score: _int(map['score']) ?? 0,
    checks: _checks(map['checks']),
    confirmations: _int(map['confirmations']) ?? 0,
    flags: _int(map['flags']) ?? 0,
    confirmedBy: _strings(map['confirmedBy']),
    deniedBy: _strings(map['deniedBy']),
    flaggedBy: _strings(map['flaggedBy']),
  );

  static List<TrustCheck> _checks(Object? raw) {
    final checks = <TrustCheck>[];
    for (final item in _list(raw)) {
      if (item is! Map) continue;
      final check = _check(Map<String, dynamic>.from(item));
      if (check != null) checks.add(check);
    }
    return checks;
  }

  static TrustCheck? _check(Map<String, dynamic> map) {
    final rawId = _string(map['id']);
    if (rawId == null) return null;
    TrustCheckId? id;
    for (final value in TrustCheckId.values) {
      if (value.name == rawId) id = value;
    }
    if (id == null) return null;
    return TrustCheck(
      id: id,
      ok: _bool(map['ok']),
      detail: _string(map['detail']),
    );
  }

  static AIAnalysis _analysis(Map<String, dynamic> map) => AIAnalysis(
    triage: _enum(Triage.values, map['triage'], Triage.monitoring),
    confidence: _double(map['confidence']) ?? 0,
    summary: _string(map['summary']) ?? '',
    observedSigns: _strings(map['observedSigns']),
    safetyAdvice: _strings(map['safetyAdvice']),
    possiblyContagious: _bool(map['possiblyContagious']) ?? false,
    contagionAdvice: _optionalStrings(map['contagionAdvice']),
    recommendedHelp: _enums(HelpType.values, map['recommendedHelp']),
    suggestedServices: [
      for (final raw in _list(map['suggestedServices']))
        if (raw is Map) _suggestedService(Map<String, dynamic>.from(raw)),
    ],
    suggestedHelpers:
        map['suggestedHelpers'] == null
            ? null
            : [
              for (final raw in _list(map['suggestedHelpers']))
                if (raw is Map)
                  _suggestedHelper(Map<String, dynamic>.from(raw)),
            ],
    forcedUrgentByRule: _bool(map['forcedUrgentByRule']) ?? false,
    followUps:
        map['followUps'] == null
            ? null
            : _enums(FollowUpId.values, map['followUps']),
    disclaimer: _string(map['disclaimer']) ?? '',
    model: _string(map['model']) ?? '',
  );

  static SuggestedService _suggestedService(Map<String, dynamic> map) =>
      SuggestedService(
        serviceId: _string(map['serviceId']) ?? '',
        type: _enum(ServiceType.values, map['type'], ServiceType.vet),
        name: _string(map['name']) ?? '',
        distanceKm: _double(map['distanceKm']) ?? 0,
      );

  static SuggestedHelper _suggestedHelper(Map<String, dynamic> map) =>
      SuggestedHelper(
        userId: _string(map['userId']) ?? '',
        name: _string(map['name']) ?? '',
        helpType: _enum(HelpType.values, map['helpType'], HelpType.transport),
        distanceKm: _double(map['distanceKm']) ?? 0,
      );

  static CaseHelper _helper(Map<String, dynamic> map) => CaseHelper(
    user: _user(map['user']),
    helpType: _enum(HelpType.values, map['helpType'], HelpType.transport),
    stage: _stage(map['stage']),
    stageAt: _date(map['stageAt']),
  );

  static NextHelp _nextHelp(Map<String, dynamic> map) => NextHelp(
    types: _enums(HelpType.values, map['types']),
    by: _string(map['by']) ?? '',
    at: _date(map['at']) ?? DateTime.now(),
  );

  static CaseEdit _edit(Map<String, dynamic> map) => CaseEdit(
    description: _string(map['description']),
    conditionTags: _optionalStrings(map['conditionTags']),
    at: _date(map['at']) ?? DateTime.now(),
  );

  // ── enums ─────────────────────────────────────────────────────────────────

  /// The API writes `in_progress`; Dart cannot name an enum value that.
  static CaseStatus _status(Object? raw) => switch (_string(raw)) {
    'in_progress' => CaseStatus.inProgress,
    'resolved' => CaseStatus.resolved,
    _ => CaseStatus.open,
  };

  static Moderation? _moderation(Object? raw) =>
      _nullableEnum(Moderation.values, raw);

  static HelperStage? _stage(Object? raw) => switch (_string(raw)) {
    'onway' => HelperStage.onWay,
    'onsite' => HelperStage.onSite,
    _ => null,
  };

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

  static List<T> _enums<T extends Enum>(List<T> values, Object? raw) => [
    for (final item in _list(raw))
      if (_nullableEnum(values, item) case final value?) value,
  ];

  static Map<FollowUpId, bool>? _answers(Object? raw) {
    if (raw is! Map) return null;
    final answers = <FollowUpId, bool>{};
    for (final entry in raw.entries) {
      final id = _nullableEnum(FollowUpId.values, entry.key);
      final value = _bool(entry.value);
      if (id != null && value != null) answers[id] = value;
    }
    return answers.isEmpty ? null : answers;
  }

  // ── primitives ────────────────────────────────────────────────────────────

  static Map<String, dynamic> _asMap(Object? raw) =>
      raw is Map ? Map<String, dynamic>.from(raw) : const {};

  static T? _mapOrNull<T>(Object? raw, T Function(Map<String, dynamic>) read) =>
      raw is Map ? read(Map<String, dynamic>.from(raw)) : null;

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

  static List<String>? _optionalStrings(Object? raw) =>
      raw is List ? _strings(raw) : null;
}
