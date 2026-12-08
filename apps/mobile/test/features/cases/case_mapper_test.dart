import 'package:flutter_test/flutter_test.dart';
import 'package:pawlink/features/adopt/data/adoption_models.dart';
import 'package:pawlink/features/cases/data/case_mapper.dart';
import 'package:pawlink/features/cases/data/case_models.dart';

/// A payload shaped like `GET /cases` items (`apps/backend/src/shared/types.ts`).
Map<String, dynamic> caseJson() => {
  'id': 'c12',
  'title': 'Chien blessé près du marché',
  'species': 'dog',
  'category': 'companion',
  'count': 1,
  'status': 'in_progress',
  'triage': 'urgent',
  'location': {
    'lat': 36.7538,
    'lng': 3.0588,
    'address': 'Bab El Oued, Alger',
  },
  'photos': ['https://res.cloudinary.com/demo/dog.jpg'],
  'description': 'Il boite et ne se laisse pas approcher.',
  'conditionTags': ['blessé'],
  'reporter': {'id': 'u1', 'name': 'Amine', 'avatar': 'https://a/u1.jpg'},
  'ai': {
    'triage': 'urgent',
    'confidence': 0.82,
    'summary': 'Boiterie marquée.',
    'observedSigns': ['boiterie'],
    'safetyAdvice': ['Ne pas le déplacer.'],
    'possiblyContagious': false,
    'recommendedHelp': ['transport', 'medical'],
    'suggestedServices': [
      {'serviceId': 's1', 'type': 'vet', 'name': 'Cabinet Amrani', 'distanceKm': 1.2},
    ],
    'forcedUrgentByRule': true,
    'followUps': ['bleeding', 'walk'],
    'disclaimer': 'Ceci ne remplace pas un vétérinaire.',
    'model': 'mock',
  },
  'trust': {
    'level': 'verified',
    'score': 70,
    'checks': [
      {'id': 'account', 'ok': true, 'detail': 'compte ancien'},
      {'id': 'photoGps', 'ok': null},
    ],
    'confirmations': 2,
    'flags': 0,
    'confirmedBy': ['u2'],
    'deniedBy': <String>[],
    'flaggedBy': <String>[],
  },
  'helpers': [
    {
      'user': {'id': 'u2', 'name': 'Sofiane', 'avatar': ''},
      'helpType': 'transport',
      'stage': 'onway',
      'stageAt': '2026-12-08T16:00:00.000Z',
    },
  ],
  'nextHelp': {
    'types': ['foster'],
    'by': 'u1',
    'at': '2026-12-08T16:05:00.000Z',
  },
  'answers': {'conscious': true, 'bleeding': false},
  'reporterOnSite': true,
  'moderation': 'approved',
  'createdAt': '2026-12-08T15:00:00.000Z',
  'updatedAt': '2026-12-08T16:00:00.000Z',
};

void main() {
  test('reads every field of a full case', () {
    final item = CaseMapper.fromJson(caseJson());

    expect(item.id, 'c12');
    expect(item.species, Species.dog);
    expect(item.category, CaseCategory.companion);
    expect(item.status, CaseStatus.inProgress);
    expect(item.triage, Triage.urgent);
    expect(item.location.lat, closeTo(36.7538, 1e-9));
    expect(item.place, 'Bab El Oued');
    expect(item.wilaya, 'Alger');
    expect(item.photos, hasLength(1));
    expect(item.reporter.name, 'Amine');

    expect(item.ai?.recommendedHelp, [HelpType.transport, HelpType.medical]);
    expect(item.ai?.suggestedServices.single.type.name, 'vet');
    expect(item.ai?.followUps, [FollowUpId.bleeding, FollowUpId.walk]);

    expect(item.trust?.level, TrustLevel.verified);
    expect(item.trust?.checks, hasLength(2));
    expect(item.trust?.checks.last.ok, isNull);

    expect(item.helpers.single.stage, HelperStage.onWay);
    expect(item.nextHelp?.types, [HelpType.foster]);
    expect(item.answers, {FollowUpId.conscious: true, FollowUpId.bleeding: false});
    expect(item.moderation, Moderation.approved);
    expect(item.isPublic, isTrue);
  });

  test('tolerates missing optionals and unknown enums', () {
    final item = CaseMapper.fromJson({
      'id': 'c13',
      'title': 'Chat',
      'species': 'dragon',
      'category': 'livestock',
      'status': 'archived',
      'triage': 'unknown-level',
      'location': {'lat': '36.5', 'lng': '3.1'},
      'description': '',
      'reporter': {'id': 'u1'},
      'createdAt': 'not-a-date',
    });

    expect(item.species, Species.other);
    expect(item.status, CaseStatus.open);
    expect(item.triage, Triage.monitoring);
    expect(item.location.lat, closeTo(36.5, 1e-9));
    expect(item.helpers, isEmpty);
    expect(item.ai, isNull);
    expect(item.trust, isNull);
    expect(item.answers, isNull);
    expect(item.createdAt, isA<DateTime>());
  });
}
