import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/tinted_button.dart';
import '../../data/report_models.dart';
import '../../providers.dart';
import 'step_header.dart';
import '../../../../core/i18n/app_strings.dart';

/// Step 2: where the animal is, from the phone's position. It must be inside
/// Algeria. Without location, a demo position is offered; a report made with
/// it is marked "not on site".
class LocationStep extends ConsumerStatefulWidget {
  const LocationStep({super.key});

  @override
  ConsumerState<LocationStep> createState() => _LocationStepState();
}

class _LocationStepState extends ConsumerState<LocationStep> {
  late final TextEditingController _address;

  @override
  void initState() {
    super.initState();
    _address = TextEditingController(
      text: ref.read(reportControllerProvider).draft.address,
    );
    // Ask as soon as the step opens, once.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = ref.read(reportControllerProvider);
      if (state.location == LocationStatus.idle &&
          state.draft.position == null) {
        ref.read(reportControllerProvider.notifier).locate();
      }
    });
  }

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final state = ref.watch(reportControllerProvider);
    final controller = ref.read(reportControllerProvider.notifier);
    final position = state.draft.position;
    final failed = switch (state.location) {
      LocationStatus.denied ||
      LocationStatus.deniedForever ||
      LocationStatus.serviceOff ||
      LocationStatus.unavailable ||
      LocationStatus.outside => true,
      _ => false,
    };
    final (failureTitleKey, failureBodyKey) = switch (state.location) {
      LocationStatus.outside => ('location.outsideTitle', 'location.outsideBody'),
      LocationStatus.deniedForever => (
        'location.deniedForeverTitle',
        'location.deniedForeverBody',
      ),
      LocationStatus.serviceOff => (
        'location.serviceOffTitle',
        'location.serviceOffBody',
      ),
      LocationStatus.unavailable => (
        'location.unavailableTitle',
        'location.unavailableBody',
      ),
      _ => ('location.deniedTitle', 'location.deniedBody'),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StepHeader(
          icon: 'assets/icons/pin.svg',
          title: context.s['location.title'],
          body: context.s['location.subtitle'],
        ),
        if (state.location == LocationStatus.locating)
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              vertical: AppSpacing.xxl,
            ),
            child: Column(
              children: [
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  context.s['location.checking'],
                  style: textTheme.titleSmall!.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        if (position != null) ...[
          if (position.isDemo)
            InfoNote(
              icon: 'assets/icons/pin.svg',
              accent: colors.monitor,
              background: colors.monitor.withValues(alpha: 0.12),
              title: context.s['location.demoTitle'],
              body: context.s['location.demoBody'],
            )
          else if (position.isMocked)
            InfoNote(
              icon: 'assets/icons/pin.svg',
              accent: colors.monitor,
              background: colors.monitor.withValues(alpha: 0.12),
              title: context.s['location.mockedTitle'],
              body: context.s['location.mockedBody'],
            )
          else
            InfoNote(
              icon: 'assets/icons/locate-fixed.svg',
              accent: colors.success,
              background: colors.success.withValues(alpha: 0.12),
              title: context.s['location.foundTitle'],
              body: context.s['location.foundBody'],
            ),
          const SizedBox(height: AppSpacing.sm),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              '${position.lat.toStringAsFixed(5)}°, '
              '${position.lng.toStringAsFixed(5)}°',
              style: textTheme.labelMedium!.copyWith(
                color: colors.textTertiary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          if (position.accuracyMeters != null)
            Text(
              context.s.fmt('location.accuracy', {
                'm': position.accuracyMeters!.round(),
              }),
              style: textTheme.labelMedium!.copyWith(color: colors.textTertiary),
            ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            key: const ValueKey('report-address'),
            controller: _address,
            onChanged: controller.setAddress,
            textCapitalization: TextCapitalization.sentences,
            style: textTheme.bodyLarge,
            decoration: InputDecoration(
              hintText: context.s['location.addressHint'],
              hintStyle: textTheme.bodyLarge!.copyWith(color: colors.textMuted),
              filled: true,
              fillColor: colors.surface,
              contentPadding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.lg,
              ),
              border: OutlineInputBorder(
                borderRadius: AppRadius.lgAll,
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: AppRadius.lgAll,
                borderSide: BorderSide(color: colors.link, width: 2),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TintedButton(
            key: const ValueKey('report-refresh-location'),
            label: context.s['location.refresh'],
            icon: 'assets/icons/locate-fixed.svg',
            onPressed: () {
              if (state.location != LocationStatus.locating) {
                unawaited(controller.locate());
              }
            },
          ),
        ],
        if (failed) ...[
          InfoNote(
            icon: 'assets/icons/pin.svg',
            accent: colors.urgent,
            background: colors.urgentContainer,
            title: context.s[failureTitleKey],
            body: context.s[failureBodyKey],
          ),
          const SizedBox(height: AppSpacing.md),
          TintedButton(
            key: const ValueKey('report-retry-location'),
            label: context.s['common.retry'],
            icon: 'assets/icons/locate-fixed.svg',
            onPressed: () => unawaited(controller.locate()),
          ),
          if (state.location == LocationStatus.deniedForever) ...[
            const SizedBox(height: AppSpacing.sm),
            TintedButton(
              key: const ValueKey('report-open-app-settings'),
              label: context.s['location.openSettings'],
              icon: 'assets/icons/locate-fixed.svg',
              onPressed: () => unawaited(Geolocator.openAppSettings()),
            ),
          ],
          if (state.location == LocationStatus.serviceOff) ...[
            const SizedBox(height: AppSpacing.sm),
            TintedButton(
              key: const ValueKey('report-open-location-settings'),
              label: context.s['location.openLocationSettings'],
              icon: 'assets/icons/locate-fixed.svg',
              onPressed: () => unawaited(Geolocator.openLocationSettings()),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: AppRadius.xlAll,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.s['location.tryDemoTitle'], style: textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    context.s['location.tryDemoBody'],
                    style: textTheme.bodyMedium!.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TintedButton(
                    key: const ValueKey('report-demo-position'),
                    label: context.s['location.useDemo'],
                    icon: 'assets/icons/pin.svg',
                    onPressed: controller.useDemoPosition,
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
