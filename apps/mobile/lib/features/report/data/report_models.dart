// What the reporter fills in. Species and condition tags mirror the web
// (`apps/web/lib/species.ts`, `ReportFlow.tsx`) so a case made here reads the
// same on both.

import '../../../core/i18n/app_strings.dart';
import '../../adopt/data/adoption_models.dart' show Species;
import '../../cases/data/case_models.dart' show CaseCategory;

/// Where the position came from, and whether it is usable.
enum LocationStatus {
  idle,
  locating,
  found,
  denied,
  deniedForever,
  serviceOff,
  unavailable,
  outside,
}

class ReportPosition {
  const ReportPosition({
    required this.lat,
    required this.lng,
    this.isDemo = false,
    this.isMocked = false,
    this.accuracyMeters,
  });

  final double lat;
  final double lng;

  /// The "position de démo" shortcut: the report is marked "not on site".
  final bool isDemo;

  /// The platform flagged this fix as mocked (developer options).
  final bool isMocked;

  /// Platform-reported precision, when known. Shown under the coordinates.
  final double? accuracyMeters;
}

/// Species the reporter can pick, in the web's order (companions first).
const reportSpecies = [
  Species.dog,
  Species.cat,
  Species.bird,
  Species.rabbit,
  Species.horse,
  Species.cow,
  Species.sheep,
  Species.goat,
  Species.camel,
  Species.donkey,
  Species.chicken,
  Species.other,
];

const _livestock = {
  Species.horse,
  Species.cow,
  Species.sheep,
  Species.goat,
  Species.camel,
  Species.donkey,
  Species.chicken,
};

CaseCategory categoryOf(Species species) =>
    _livestock.contains(species)
        ? CaseCategory.livestock
        : CaseCategory.companion;

/// Display name of the draft's animal: the free text when "other" was
/// picked (falling back to the generic label), else the species label.
String draftSpeciesName(AppStrings s, ReportDraft draft) {
  final species = draft.species;
  if (species == null || species == Species.other) {
    final name = draft.otherName.trim();
    return name.isNotEmpty ? name : s['species.other'];
  }
  return s['species.${species.name}'];
}

/// Bundled illustration of a species; every pickable species has one.
/// (`other` has none, so the picker shows the paw icon.)
String? speciesIllustration(Species species) => switch (species) {
  Species.dog => 'assets/illustrations/dog.png',
  Species.cat => 'assets/illustrations/cat.png',
  Species.bird => 'assets/illustrations/bird.png',
  Species.horse => 'assets/illustrations/horse.png',
  Species.cow => 'assets/illustrations/cow.png',
  Species.sheep => 'assets/illustrations/sheep.png',
  Species.goat => 'assets/illustrations/goat.png',
  Species.camel => 'assets/illustrations/camel.png',
  Species.donkey => 'assets/illustrations/donkey.png',
  Species.rabbit => 'assets/illustrations/rabbit.png',
  Species.chicken => 'assets/illustrations/chicken.png',
  Species.other => null,
};

class ConditionTag {
  const ConditionTag(this.id, this.labelKey, {this.highlight = false});

  /// Stored on the case; the same ids as the web.
  final String id;

  /// Localization key in AppStrings (`tag.<id>`), resolved at display time.
  final String labelKey;

  /// Drawn in the urgent color when selected. Only a visual cue: the triage
  /// rules have their own list.
  final bool highlight;
}

const conditionTags = [
  ConditionTag('injured', 'tag.injured', highlight: true),
  ConditionTag('bleeding', 'tag.bleeding', highlight: true),
  ConditionTag('burned', 'tag.burned', highlight: true),
  ConditionTag('trapped', 'tag.trapped', highlight: true),
  ConditionTag('smoke', 'tag.smoke', highlight: true),
  ConditionTag('breathing', 'tag.breathing', highlight: true),
  ConditionTag('lost', 'tag.lost'),
  ConditionTag('abandoned', 'tag.abandoned'),
  ConditionTag('thin', 'tag.thin'),
  ConditionTag('dehydrated', 'tag.dehydrated'),
  ConditionTag('limping', 'tag.limping'),
  ConditionTag('not-eating', 'tag.not-eating'),
  ConditionTag('eyes', 'tag.eyes'),
  ConditionTag('sneezing', 'tag.sneezing'),
  ConditionTag('skin', 'tag.skin'),
  ConditionTag('coughing', 'tag.coughing'),
  ConditionTag('young', 'tag.young'),
  ConditionTag('needs-food', 'tag.needs-food'),
];

String tagLabel(AppStrings s, String id) {
  for (final tag in conditionTags) {
    if (tag.id == id) return s[tag.labelKey];
  }
  return id;
}

/// Shortest description that counts when no tag is selected (web: > 6).
const int minDescriptionLength = 7;

/// A report being written.
class ReportDraft {
  const ReportDraft({
    this.photoPath,
    this.position,
    this.address = '',
    this.species,
    this.otherName = '',
    this.count = 1,
    this.tags = const [],
    this.description = '',
  });

  /// Local file picked from the camera or the gallery.
  final String? photoPath;
  final ReportPosition? position;
  final String address;
  final Species? species;

  /// Free-text animal name, only for [Species.other] ("Renard", "Sanglier"…).
  final String otherName;
  final int count;

  /// Tag ids, in the order they were picked.
  final List<String> tags;
  final String description;

  bool get hasEnoughSituation =>
      tags.isNotEmpty || description.trim().length >= minDescriptionLength;

  ReportDraft copyWith({
    String? photoPath,
    bool clearPhoto = false,
    ReportPosition? position,
    String? address,
    Species? species,
    String? otherName,
    int? count,
    List<String>? tags,
    String? description,
  }) => ReportDraft(
    photoPath: clearPhoto ? null : photoPath ?? this.photoPath,
    position: position ?? this.position,
    address: address ?? this.address,
    species: species ?? this.species,
    otherName: otherName ?? this.otherName,
    count: count ?? this.count,
    tags: tags ?? this.tags,
    description: description ?? this.description,
  );
}
