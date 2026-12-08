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
  String message(String subject) => switch (this) {
    NotificationKind.adoptRequest => '$subject veut adopter un de vos animaux',
    NotificationKind.adoptAccepted =>
      'Votre demande pour $subject a été acceptée. Vous pouvez appeler le propriétaire.',
    NotificationKind.adoptDeclined =>
      'Votre demande pour $subject a été refusée',
    NotificationKind.listingApproved => '$subject est maintenant publié',
    NotificationKind.listingRejected =>
      '$subject a été refusé par la modération',
    NotificationKind.booking => 'Nouvelle demande de rendez-vous de $subject',
    NotificationKind.bookingConfirmed =>
      '$subject a confirmé votre rendez-vous',
    NotificationKind.bookingDeclined =>
      '$subject ne peut pas prendre votre rendez-vous',
    NotificationKind.help => '$subject propose son aide sur votre signalement',
    NotificationKind.review => '$subject a laissé un avis',
    NotificationKind.serviceApproved => '$subject est vérifié et visible',
    NotificationKind.proActive =>
      'PawLink Pro est actif. Votre fiche est mise en avant.',
    NotificationKind.confirmAsk =>
      'Près de vous : $subject. Voyez-vous cet animal ? Votre réponse vérifie le signalement.',
    NotificationKind.caseConfirmed =>
      "Quelqu'un près de l'animal a confirmé votre signalement : $subject",
    NotificationKind.editApproved =>
      'Vos modifications de $subject sont en ligne',
    NotificationKind.editRejected =>
      "Vos modifications de $subject n'ont pas été validées",
    NotificationKind.resolved => '$subject a marqué un cas comme résolu',
    NotificationKind.nearbyCase =>
      "Un animal a besoin d'aide près de vous : $subject",
    NotificationKind.adoptCancelled =>
      "$subject a annulé sa demande d'adoption",
    NotificationKind.adoptDone => "$subject est officiellement adopté. Merci !",
    NotificationKind.bookingCancelled => '$subject a annulé un rendez-vous',
    NotificationKind.helperOnWay => "$subject est en route vers l'animal",
    NotificationKind.helperOnSite => "$subject est avec l'animal",
    NotificationKind.nextHelp =>
      "Besoin d'aide en plus sur un cas près de vous : $subject",
  };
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

  String get message => kind.message(subject);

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
