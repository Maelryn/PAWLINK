import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_config.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../auth/providers.dart';
import '../../cases/providers.dart';
import '../data/notification_models.dart';
import '../providers.dart';
import '../../services/presentation/service_format.dart' show timeAgo;
import '../../../core/i18n/app_strings.dart';

/// Where a notification leads on mobile, translated from the web `href`
/// (`/services/s2`, `/cases/<id>#verify`, `/account?tab=…`).
({String route, String? caseId}) notificationTarget(String href) {
  final path = href.split('#').first.split('?').first;

  if (path.startsWith('/services/')) {
    return (route: AppRoutes.serviceDetail(path.substring(10)), caseId: null);
  }
  if (path.startsWith('/adopter/')) {
    return (route: AppRoutes.adoptDetail(path.substring(9)), caseId: null);
  }
  if (path.startsWith('/adoptions/')) {
    return (route: AppRoutes.adoptDetail(path.substring(11)), caseId: null);
  }
  if (path.startsWith('/cases/')) {
    return (route: AppRoutes.map, caseId: path.substring(7));
  }
  // Web account tabs (pro, requests…) have no mobile equivalent yet.
  return (route: AppRoutes.settings, caseId: null);
}

/// Notifications screen (`/notifications`): the account's activity, newest
/// first. Tapping one marks it read and opens what it is about.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final notifications = ref.watch(notificationsProvider);
    final signedOut =
        ApiConfig.on(ApiFeature.notifications) &&
        ref.watch(authControllerProvider).user == null;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SafeArea(
          child: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back),
                    tooltip: context.s['common.back'],
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      context.s['settings.notifications'],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  notifications.maybeWhen(
                    data:
                        (items) =>
                            items.any((n) => !n.read)
                                ? TextButton(
                                  onPressed:
                                      () =>
                                          ref
                                              .read(notificationActionsProvider)
                                              .markAllRead(),
                                  child: Text(context.s['notif.markAllRead']),
                                )
                                : const SizedBox.shrink(),
                    orElse: () => const SizedBox.shrink(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (signedOut)
                _SignInCard()
              else
                notifications.when(
                  loading:
                      () => const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                  error:
                      (error, _) => _ErrorCard(
                        message:
                            error is ApiException
                                ? error.localized(context.s)
                                : context.s['notif.loadError'],
                        onRetry: () => ref.invalidate(notificationsProvider),
                      ),
                  data:
                      (items) =>
                          items.isEmpty
                              ? const _EmptyCard()
                              : Column(
                                children: [
                                  for (final notification in items) ...[
                                    _NotificationTile(
                                      notification: notification,
                                    ),
                                    const SizedBox(height: 10),
                                  ],
                                ],
                              ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationTile extends ConsumerWidget {
  const _NotificationTile({required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final unread = !notification.read;

    return Material(
      color: colors.glass,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.glassBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(context, ref),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color:
                      unread ? colors.primaryContainer : colors.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: SvgPicture.asset(
                    notificationIcon(notification.kind),
                    width: 19,
                    height: 19,
                    colorFilter: ColorFilter.mode(
                      unread ? colors.primary : colors.textTertiary,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notification.messageFor(context.s),
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 14,
                        height: 1.4,
                        fontWeight: unread ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      timeAgo(context.s, notification.createdAt),
                      style: TextStyle(
                        color: colors.textTertiary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (unread) ...[
                const SizedBox(width: 10),
                Container(
                  width: 9,
                  height: 9,
                  margin: const EdgeInsets.only(top: 5),
                  decoration: BoxDecoration(
                    color: colors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final target = notificationTarget(notification.href);
    final actions = ref.read(notificationActionsProvider);
    await actions.markRead(notification);
    if (!context.mounted) return;

    if (target.caseId != null) {
      ref.read(caseActionsProvider).showOnMap(target.caseId!);
      context.go(target.route);
    } else {
      context.push(target.route);
    }
  }
}

/// The icon of a kind: the shape of the event, not decoration.
String notificationIcon(NotificationKind kind) => switch (kind) {
  NotificationKind.booking ||
  NotificationKind.bookingConfirmed ||
  NotificationKind.bookingDeclined ||
  NotificationKind.bookingCancelled => 'assets/icons/calendar.svg',
  NotificationKind.adoptRequest ||
  NotificationKind.adoptAccepted ||
  NotificationKind.adoptDeclined ||
  NotificationKind.adoptCancelled ||
  NotificationKind.adoptDone => 'assets/icons/heart.svg',
  NotificationKind.review => 'assets/icons/message-circle.svg',
  NotificationKind.listingRejected ||
  NotificationKind.editRejected => 'assets/icons/x.svg',
  NotificationKind.serviceApproved ||
  NotificationKind.proActive ||
  NotificationKind.listingApproved ||
  NotificationKind.editApproved => 'assets/icons/badge-check.svg',
  NotificationKind.help ||
  NotificationKind.helperOnWay ||
  NotificationKind.helperOnSite ||
  NotificationKind.nextHelp ||
  NotificationKind.confirmAsk ||
  NotificationKind.caseConfirmed ||
  NotificationKind.nearbyCase ||
  NotificationKind.resolved => 'assets/icons/paw-print.svg',
};

class _EmptyCard extends StatelessWidget {
  const _EmptyCard();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: colors.surfaceVariant,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/bell.svg',
                width: 32,
                height: 32,
                colorFilter: ColorFilter.mode(
                  colors.textTertiary,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            context.s['notif.emptyTitle'],
            style: TextStyle(color: colors.textSecondary, fontSize: 15),
          ),
          const SizedBox(height: 6),
          Text(
            context.s['notif.emptyBody'],
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.textTertiary, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _SignInCard extends StatelessWidget {
  const _SignInCard();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.glass,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.s['notif.signInTitle'],
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            context.s['notif.signInBody'],
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: context.s['settings.login'],
            onPressed: () => context.push(AppRoutes.login),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.glass,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            message,
            style: TextStyle(color: colors.textSecondary, fontSize: 14),
          ),
          const SizedBox(height: 14),
          PrimaryButton(label: context.s['common.retry'], onPressed: onRetry),
        ],
      ),
    );
  }
}
