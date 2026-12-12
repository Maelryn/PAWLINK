import '../../../core/i18n/app_strings.dart';
import '../../../core/i18n/demo_texts.dart';

/// The API's `AppNotification` (`apps/backend/src/shared/types.ts`), with the
/// French wording coming from the web's own catalogue (`i18n/fr.ts`).
enum NotificationKind {
  adoptRequest,
  adoptAccepted,
  adoptDeclined,
  listingApproved,
  listingRejected,
  booking,
  bookingConfirmed,
  bookingDeclined,
  help,
  review,
  serviceApproved,
  proActive,
  confirmAsk,
  caseConfirmed,
  editApproved,
  editRejected,
  resolved,
  nearbyCase,
  adoptCancelled,
  adoptDone,
  bookingCancelled,
  helperOnWay,
  helperOnSite,
  nextHelp;

  /// Fallback unknown kind, so a new backend kind never breaks the list.
  static NotificationKind fromWire(String? raw) {
    for (final kind in values) {
      if (kind.name == raw) return kind;
    }
    return help;
  }

  /// The sentence shown for a notification about [subject]; mirrors the web.
  String messageFor(AppStrings strings, String subject) =>
      strings.fmt('notif.kind.$name', {'subject': demoSubject(strings, subject)});
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.subject,
    required this.href,
    required this.read,
    required this.createdAt,
  });

  final String id;
  final NotificationKind kind;

  /// Name of the person / animal / place mentioned in the message.
  final String subject;

  /// Where the notification points, as a web path (`/services/s2`, …).
  final String href;
  final bool read;
  final DateTime createdAt;

  String messageFor(AppStrings strings) => kind.messageFor(strings, subject);

  AppNotification markRead() => AppNotification(
    id: id,
    kind: kind,
    subject: subject,
    href: href,
    read: true,
    createdAt: createdAt,
  );

  static AppNotification? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    if (id is! String) return null;
    return AppNotification(
      id: id,
      kind: NotificationKind.fromWire(
        raw['kind'] is String ? raw['kind'] as String : null,
      ),
      subject: raw['subject'] is String ? raw['subject'] as String : '',
      href: raw['href'] is String ? raw['href'] as String : '',
      read: raw['read'] == true,
      createdAt:
          DateTime.tryParse('${raw['createdAt']}')?.toLocal() ?? DateTime.now(),
    );
  }
}
