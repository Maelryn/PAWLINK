import 'package:flutter/material.dart';

import '../../../core/i18n/app_strings.dart';
import '../../adopt/presentation/adopt_format.dart' show formatDate;
import '../data/service_models.dart';

/// "mar. 28 oct. 2026" from a stored `yyyy-MM-dd`.
String formatBookingDay(AppStrings s, String isoDate) {
  final d = DateTime.parse(isoDate);
  return '${s['weekday.${d.weekday}']} ${formatDate(s, d)}';
}

/// "09:05" from the time picker.
String formatClock(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:'
    '${t.minute.toString().padLeft(2, '0')}';

String reviewCountLabel(AppStrings s, int n) =>
    s.fmt(n == 1 ? 'reviews.one' : 'reviews.other', {'count': n});

/// "il y a 3 j", falling back to the date after a month.
String timeAgo(AppStrings s, DateTime when, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(when);
  if (diff.inMinutes < 1) return s['relative.now'];
  if (diff.inMinutes < 60) {
    return s.fmt('relative.minutes', {'count': diff.inMinutes});
  }
  if (diff.inHours < 24) return s.fmt('relative.hours', {'count': diff.inHours});
  if (diff.inDays < 30) return s.fmt('relative.days', {'count': diff.inDays});
  return formatDate(s, when);
}

/// Status of the viewer's appointment request (web `market.status`, with the
/// clinic as the one who answers).
String bookingStatusLabel(AppStrings s, BookingStatus status) =>
    switch (status) {
      BookingStatus.sent => s['booking.status.sent'],
      BookingStatus.confirmed => s['booking.status.confirmed'],
      BookingStatus.declined => s['booking.status.declined'],
      BookingStatus.cancelled => s['booking.status.cancelled'],
    };
