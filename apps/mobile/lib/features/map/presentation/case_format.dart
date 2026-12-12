import 'package:flutter/painting.dart';

import '../../../core/i18n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../adopt/data/adoption_models.dart' show Species;
import '../../cases/data/case_models.dart';

/// Pin, label and dot color of a triage level.
Color triageColor(AppColors colors, Triage triage) => switch (triage) {
  Triage.urgent => colors.urgent,
  Triage.monitoring => colors.monitor,
  Triage.stable => colors.success,
};

String triageLabel(AppStrings s, Triage triage) => switch (triage) {
  Triage.urgent => s['triage.urgent'],
  Triage.monitoring => s['triage.monitoring'],
  Triage.stable => s['triage.stable'],
};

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

/// "il y a 11 min", "il y a 3 h", "il y a 2 j" (localized by [s]).
String timeAgo(AppStrings s, DateTime date, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(date);
  if (diff.inMinutes < 1) return s['relative.now'];
  if (diff.inMinutes < 60) {
    return s.fmt('relative.minutes', {'count': diff.inMinutes});
  }
  if (diff.inHours < 24) return s.fmt('relative.hours', {'count': diff.inHours});
  return s.fmt('relative.days', {'count': diff.inDays});
}

/// "Larbaâ Nath Irathen · il y a 11 min".
String caseSubtitle(AppStrings s, Case c) {
  final where = c.place ?? c.wilaya;
  final ago = timeAgo(s, c.createdAt);
  return where == null ? ago : '$where · $ago';
}

/// The most urgent level among [cases] (urgent comes first in the enum).
Triage mostUrgent(Iterable<Case> cases) =>
    cases.map((c) => c.triage).reduce((a, b) => a.index <= b.index ? a : b);
