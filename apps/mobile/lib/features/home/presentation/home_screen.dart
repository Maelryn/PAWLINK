import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_background.dart';
import '../providers.dart';
import 'widgets/action_card.dart';
import '../../../shared/widgets/brand_header.dart';
import 'widgets/home_hero.dart';
import 'widgets/nearby_card.dart';
import '../../../core/i18n/app_strings.dart';

/// Accueil: header, hero, "Agir maintenant" cards and the live-map teaser.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  /// Clearance for the floating bottom nav (Make: 104px).
  static const double _navClearance = 104;
  static const double _gridGap = 10;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final nearby = ref.watch(nearbySummaryProvider);

    void report() => context.push(AppRoutes.report);

    final actions = [
      ActionCard(
        key: const ValueKey('home-action-report'),
        title: context.s['home.reportTitle'],
        subtitle: context.s['home.reportSubtitle'],
        illustration: 'assets/illustrations/camera.png',
        tone: AppTone.blue,
        onTap: report,
      ),
      ActionCard(
        key: const ValueKey('home-action-adopt'),
        title: context.s['nav.adopt'],
        subtitle: context.s['home.adoptSubtitle'],
        illustration: 'assets/illustrations/heart.png',
        tone: AppTone.pink,
        onTap: () => context.go(AppRoutes.adopt),
      ),
      ActionCard(
        key: const ValueKey('home-action-services'),
        title: context.s['nav.services'],
        subtitle: context.s['home.servicesSubtitle'],
        illustration: 'assets/illustrations/stethoscope.png',
        tone: AppTone.mint,
        onTap: () => context.go(AppRoutes.services),
      ),
      ActionCard(
        key: const ValueKey('home-action-emergency'),
        title: context.s['home.emergencyTitle'],
        subtitle: context.s['home.emergencySubtitle'],
        illustration: 'assets/illustrations/fire.png',
        tone: AppTone.peach,
        onTap: () => context.go(AppRoutes.map),
      ),
    ];

    return AppBackground(
      child: SingleChildScrollView(
        padding: AppSpacing.screenPadding.add(
          EdgeInsetsDirectional.only(bottom: _navClearance + bottomInset),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Settings has no destination yet.
            BrandHeader(
              onSettings: () => context.push(AppRoutes.settings),
              onNotifications: () => context.push(AppRoutes.notifications),
              onLogoTap: () => context.go(AppRoutes.home),
            ),
            HomeHero(onReport: report),
            const SizedBox(height: AppSpacing.sm),
            Text(
              context.s['home.actNow'].toUpperCase(),
              style: textTheme.labelMedium!.copyWith(color: colors.link),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(context.s['home.whatToDo'], style: textTheme.headlineSmall),
            const SizedBox(height: 14),
            for (var i = 0; i < actions.length; i += 2) ...[
              if (i > 0) const SizedBox(height: _gridGap),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: actions[i]),
                    const SizedBox(width: _gridGap),
                    Expanded(child: actions[i + 1]),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            nearby.maybeWhen(
              data:
                  (summary) => NearbyCard(
                    summary: summary,
                    onTap: () => context.go(AppRoutes.map),
                  ),
              orElse: () => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
