import '../../../core/i18n/app_strings.dart';
import '../data/adoption_models.dart';
import '../../../core/i18n/demo_texts.dart';

/// "3 mois", "1 an", "3 ans" from an age in months.
String formatAge(AppStrings s, int months) {
  if (months < 12) return s.fmt('age.months', {'count': months});
  final years = months ~/ 12;
  return years == 1
      ? s['age.year']
      : s.fmt('age.years', {'count': years});
}

/// Make shows the sex as a symbol next to the name.
String sexSymbol(AnimalSex sex) => sex == AnimalSex.female ? '♀' : '♂';

String speciesLabel(AppStrings s, Species species) => switch (species) {
  Species.dog => s['species.dog'],
  Species.cat => s['species.cat'],
  Species.bird => s['species.bird'],
  Species.horse => s['species.horse'],
  Species.cow => s['species.cow'],
  Species.sheep => s['species.sheep'],
  Species.goat => s['species.goat'],
  Species.camel => s['species.camel'],
  Species.donkey => s['species.donkey'],
  Species.rabbit => s['species.rabbit'],
  Species.chicken => s['species.chicken'],
  Species.other => s['species.other'],
};

String sexLabel(AppStrings s, AnimalSex sex) =>
    s[sex == AnimalSex.female ? 'sex.female' : 'sex.male'];

String housingLabel(AppStrings s, HousingType housing) => switch (housing) {
  HousingType.apartment => s['housing.apartment'],
  HousingType.house => s['housing.house'],
  HousingType.farm => s['housing.farm'],
};

/// Status of the viewer's own request (web `market.status`).
String requestStatusLabel(AppStrings s, RequestStatus status) =>
    switch (status) {
      RequestStatus.sent => s['adopt.status.sent'],
      RequestStatus.accepted => s['adopt.status.accepted'],
      RequestStatus.declined => s['adopt.status.declined'],
      RequestStatus.cancelled => s['adopt.status.cancelled'],
    };

/// "12 août 2026" style, as the web prints vaccine and history dates.
String formatDate(AppStrings s, DateTime d) => s.fmt('date.template', {
  'day': d.day,
  'month': s['month.${d.month}'],
  'year': d.year,
});

/// "Jack Russell · Tizi Ouzou"; falls back to the species without a breed.
String petDetail(AppStrings s, AdoptionProfile p) {
  final place = p.location.address;
  final what = p.breed == null ? speciesLabel(s, p.species) : demoText(s, p.breed!);
  return place == null ? what : '$what · $place';
}
