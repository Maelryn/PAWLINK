// The safety-rule layer of the web triage (`apps/web/lib/ai/analyze.ts`),
// ported alone: no AI call, no diagnosis. Danger words always force "urgent",
// the rules and the reporter's answers can only raise the level, and the
// advice always ends with "see a vet".

import '../../../core/i18n/app_strings.dart';
import '../../adopt/data/adoption_models.dart' show Species;
import '../../cases/data/case_models.dart';

class TriageInput {
  const TriageInput({
    required this.species,
    required this.speciesName,
    required this.count,
    required this.description,
    required this.conditionTags,
    this.answers = const {},
  });

  final Species species;

  /// Display name of the species, for the summary sentence.
  final String speciesName;
  final int count;
  final String description;
  final List<String> conditionTags;

  /// The reporter's answers to the quick questions. They can only raise the
  /// urgency.
  final Map<FollowUpId, bool> answers;

  TriageInput withAnswers(Map<FollowUpId, bool> answers) => TriageInput(
    species: species,
    speciesName: speciesName,
    count: count,
    description: description,
    conditionTags: conditionTags,
    answers: answers,
  );
}

const _urgentTags = {'trapped', 'bleeding', 'breathing', 'fire', 'burned'};
const _urgentKeywords = [
  // fr
  'saign', 'sang', 'feu', 'brûl', 'brul', 'piég', 'coinc', 'respir',
  'inconscient', 'percut', 'fractur', 'empoison', 'convuls',
  // en
  'bleed', 'blood', 'fire', 'burn', 'trapped', 'stuck', 'breath',
  'unconscious', 'hit by', 'poison', 'seizure',
  // ar / darija
  'نزيف', 'دم', 'حريق', 'نار', 'محاصر', 'تنفس', 'حروق', 'مسموم',
  'ضربتو طوموبيل',
];
const _contagiousTags = {'eyes', 'sneezing', 'skin', 'itching', 'coughing'};
const _contagiousKeywords = [
  'gale',
  'mange',
  'toux',
  'cough',
  'diarr',
  'vomi',
  'teigne',
  'سعال',
  'إسهال',
  'جرب',
];
const _monitorTags = {
  'injured', 'lost', 'stressed', 'thin', 'dehydrated', 'limping',
  'not-eating', 'heat', 'young', 'abandoned', //
  ..._contagiousTags,
};
const _injuredTags = {
  'injured',
  'limping',
  'trapped',
  'burned',
  'breathing',
  'bleeding',
};

/// Tag id -> AppStrings key (`triage.sign.<tag>`), resolved in analyzeReport.
const _signs = {
  'trapped': 'triage.sign.trapped',
  'smoke': 'triage.sign.smoke',
  'fire': 'triage.sign.fire',
  'burned': 'triage.sign.burned',
  'injured': 'triage.sign.injured',
  'bleeding': 'triage.sign.bleeding',
  'stressed': 'triage.sign.stressed',
  'lost': 'triage.sign.lost',
  'breathing': 'triage.sign.breathing',
  'abandoned': 'triage.sign.abandoned',
  'young': 'triage.sign.young',
  'evacuated': 'triage.sign.evacuated',
  'needs-food': 'triage.sign.needs-food',
  'needs-shelter': 'triage.sign.needs-shelter',
  'thin': 'triage.sign.thin',
  'eyes': 'triage.sign.eyes',
  'sneezing': 'triage.sign.sneezing',
  'dehydrated': 'triage.sign.dehydrated',
  'skin': 'triage.sign.skin',
  'itching': 'triage.sign.itching',
  'limping': 'triage.sign.limping',
  'coughing': 'triage.sign.coughing',
  'not-eating': 'triage.sign.not-eating',
  'heat': 'triage.sign.heat',
};

const _healthyKey = 'triage.sign.healthy';
const _notConsciousKey = 'triage.sign.notConscious';
const _heavyBleedingKey = 'triage.sign.heavyBleeding';
const _cantWalkKey = 'triage.sign.cantWalk';
const _notEatingKey = 'triage.sign.notEating';

const _adviceDistanceKey = 'triage.advice.distance';
const _adviceNoFoodKey = 'triage.advice.noFood';
const _adviceCoolKey = 'triage.advice.cool';
const _adviceNoOintmentKey = 'triage.advice.noOintment';
const _adviceSmokeKey = 'triage.advice.smoke';
const _advicePressureKey = 'triage.advice.pressure';
const _adviceWaterKey = 'triage.advice.water';
const _adviceWarmKey = 'triage.advice.warm';
const _adviceYourSafetyKey = 'triage.advice.yourSafety';
const _adviceIsolateKey = 'triage.advice.isolate';
const _adviceBowlsKey = 'triage.advice.bowls';
const _adviceHandsKey = 'triage.advice.hands';
const _adviceVetKey = 'triage.advice.vet';
const _adviceHerdKey = 'triage.advice.herd';

const _herdSpecies = {
  Species.sheep,
  Species.goat,
  Species.cow,
  Species.camel,
  Species.chicken,
};

const _disclaimerKey = 'triage.disclaimer';

int _rank(Triage t) => switch (t) {
  Triage.stable => 0,
  Triage.monitoring => 1,
  Triage.urgent => 2,
};

Triage _raise(Triage t, Triage to) => _rank(to) > _rank(t) ? to : t;

String _summary(AppStrings s, Triage triage, String species, int n) {
  final name = species.toLowerCase();
  final params = {'name': name, 'count': n};
  return switch (triage) {
    Triage.urgent =>
      s.fmt(n > 1 ? 'triage.summary.urgentOther' : 'triage.summary.urgentOne', params),
    Triage.monitoring =>
      s.fmt(
        n > 1 ? 'triage.summary.monitoringOther' : 'triage.summary.monitoringOne',
        params,
      ),
    Triage.stable =>
      s.fmt(n > 1 ? 'triage.summary.stableOther' : 'triage.summary.stableOne', params),
  };
}

/// Runs the rules. Same input, same output: nothing random, nothing remote.
AIAnalysis analyzeReport(AppStrings s, TriageInput input) {
  final text = input.description.toLowerCase();
  final tags = input.conditionTags;
  final answers = input.answers;

  final ruleHit =
      tags.any(_urgentTags.contains) ||
      _urgentKeywords.any((k) => text.contains(k.toLowerCase()));
  final contagious =
      tags.any(_contagiousTags.contains) ||
      _contagiousKeywords.any((k) => text.contains(k.toLowerCase()));

  var triage =
      tags.any(_monitorTags.contains) || contagious
          ? Triage.monitoring
          : Triage.stable;

  // Not conscious or heavy bleeding = urgent; can't walk = one level up; not
  // eating = at least "to watch".
  final answeredUrgent =
      answers[FollowUpId.conscious] == false ||
      answers[FollowUpId.bleeding] == true;
  if (answers[FollowUpId.walk] == false) {
    triage = _raise(
      triage,
      triage == Triage.stable ? Triage.monitoring : Triage.urgent,
    );
  }
  if (answers[FollowUpId.eating] == false) {
    triage = _raise(triage, Triage.monitoring);
  }
  final forcedUrgentByRule =
      (ruleHit || answeredUrgent) && triage != Triage.urgent;
  if (ruleHit || answeredUrgent) triage = Triage.urgent;

  final observedSigns = [
    for (final tag in tags)
      if (_signs[tag] != null) s[_signs[tag]!],
  ];
  if (answers[FollowUpId.conscious] == false) {
    observedSigns.insert(0, s[_notConsciousKey]);
  }
  if (answers[FollowUpId.bleeding] == true) {
    observedSigns.insert(0, s[_heavyBleedingKey]);
  }
  if (answers[FollowUpId.walk] == false) observedSigns.add(s[_cantWalkKey]);
  if (answers[FollowUpId.eating] == false) observedSigns.add(s[_notEatingKey]);
  if (observedSigns.isEmpty) observedSigns.add(s[_healthyKey]);

  final advice = <String>{
    if (tags.contains('fire') ||
        tags.contains('smoke') ||
        tags.contains('trapped'))
      s[_adviceYourSafetyKey],
    if (tags.contains('burned')) ...[s[_adviceCoolKey], s[_adviceNoOintmentKey]],
    if (tags.contains('smoke') || tags.contains('breathing')) s[_adviceSmokeKey],
    if (tags.contains('bleeding') || answers[FollowUpId.bleeding] == true)
      s[_advicePressureKey],
    if (tags.contains('dehydrated') ||
        tags.contains('heat') ||
        tags.contains('burned'))
      s[_adviceWaterKey],
    if (tags.contains('young')) s[_adviceWarmKey],
    if (input.count > 2 && _herdSpecies.contains(input.species)) s[_adviceHerdKey],
    if (triage != Triage.stable) s[_adviceDistanceKey],
  };
  // Five at most, but the last two always stay: no medication, see a vet. (The
  // web cut the list at five and could drop the vet.)
  final closing = [s[_adviceNoFoodKey], s[_adviceVetKey]];
  final safetyAdvice = [...advice.take(5 - closing.length), ...closing];

  final help = <HelpType>{
    if (tags.any(
          const {
            'injured', 'bleeding', 'burned', 'breathing', 'limping',
            'coughing', 'eyes', 'skin', 'not-eating', //
          }.contains,
        ) ||
        triage == Triage.urgent)
      HelpType.medical,
    if (tags.any(const {'trapped', 'injured', 'burned', 'bleeding'}.contains))
      HelpType.transport,
    if (tags.any(const {'trapped', 'lost'}.contains)) HelpType.search,
    if (tags.any(
      const {'needs-food', 'dehydrated', 'thin', 'evacuated'}.contains,
    ))
      HelpType.food,
    if (tags.any(const {'needs-shelter', 'evacuated'}.contains))
      HelpType.boarding,
    if (tags.any(const {'abandoned', 'young'}.contains)) HelpType.foster,
  };
  if (help.isEmpty) help.add(HelpType.foster);

  // What is still worth asking: the most important first, at most two, never
  // what the report already says.
  final injured = tags.any(_injuredTags.contains) || ruleHit;
  final followUps =
      [
        if (injured && answers[FollowUpId.conscious] == null)
          FollowUpId.conscious,
        if (injured &&
            !tags.contains('bleeding') &&
            answers[FollowUpId.bleeding] == null)
          FollowUpId.bleeding,
        if ((injured || tags.contains('young')) &&
            !tags.contains('limping') &&
            answers[FollowUpId.walk] == null)
          FollowUpId.walk,
        if (tags.any(const {'thin', 'lost', 'abandoned', 'young'}.contains) &&
            !tags.any(const {'not-eating', 'dehydrated'}.contains) &&
            answers[FollowUpId.eating] == null)
          FollowUpId.eating,
      ].take(2).toList();

  return AIAnalysis(
    triage: triage,
    // Rules give no confidence figure; the result screen does not show one.
    confidence: 0,
    summary: _summary(s, triage, input.speciesName, input.count),
    observedSigns: observedSigns,
    safetyAdvice: safetyAdvice,
    possiblyContagious: contagious,
    contagionAdvice:
        contagious ? [s[_adviceIsolateKey], s[_adviceBowlsKey], s[_adviceHandsKey]] : null,
    recommendedHelp: help.toList(),
    forcedUrgentByRule: forcedUrgentByRule,
    followUps: followUps.isEmpty ? null : followUps,
    disclaimer: s[_disclaimerKey],
    model: 'rules',
  );
}
