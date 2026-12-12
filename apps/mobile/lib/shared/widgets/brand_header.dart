import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../features/notifications/providers.dart';
import 'gradient_text.dart';
import '../../core/i18n/app_strings.dart';

/// Brand icon asset for the current theme.
String brandIconAsset(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? 'assets/brand/pawlink-icon-dark.svg'
        : 'assets/brand/pawlink-icon-light.svg';

/// Logo and wordmark on the start side; notifications bell and settings
/// buttons on the end side.
class BrandHeader extends ConsumerWidget {
  const BrandHeader({
    super.key,
    required this.onSettings,
    required this.onNotifications,
    required this.onLogoTap,
  });

  final VoidCallback onSettings;
  final VoidCallback onNotifications;

  /// Tapping the brand goes home (like the web logo link).
  final VoidCallback onLogoTap;

  static const double _minHeight = 76;
  static const double _minTopPadding = 10;
  static const double _logoSize = 34;
  static const double _logoGap = 8;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final brightness = Theme.of(context).brightness;
    final topInset = MediaQuery.paddingOf(context).top;
    final unread = ref.watch(unreadNotificationsProvider);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _minHeight),
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          top: topInset > _minTopPadding ? topInset : _minTopPadding,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // The brand name is Latin: it keeps its order in RTL. The
            // padded, opaque gesture area makes the whole lockup (logo +
            // wordmark + breathing room) tappable, not just the glyphs.
            Semantics(
              button: true,
              label: context.s['nav.home'],
              child: ExcludeSemantics(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onLogoTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 10,
                    ),
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                _logoSize * 0.225,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: colors.primary.withValues(alpha: 0.25),
                                  blurRadius: 9,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: SvgPicture.asset(
                              brandIconAsset(context),
                              width: _logoSize,
                              height: _logoSize,
                            ),
                          ),
                          const SizedBox(width: _logoGap),
                          GradientText(
                            'pawlink',
                            gradient: colors.brandGradient,
                            style: Theme.of(
                              context,
                            ).textTheme.headlineSmall!.copyWith(
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            _HeaderBell(
              unread: unread,
              onTap: onNotifications,
              brightness: brightness,
            ),
            const SizedBox(width: 8),
            Semantics(
              button: true,
              label: context.s['settings.title'],
              child: ExcludeSemantics(
                child: _HeaderIconButton(
                  icon: 'assets/icons/settings.svg',
                  onTap: onSettings,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Round glass bell with the unread count as a badge.
class _HeaderBell extends StatelessWidget {
  const _HeaderBell({
    required this.unread,
    required this.onTap,
    required this.brightness,
  });

  final int? unread;
  final VoidCallback onTap;
  final Brightness brightness;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final count = unread ?? 0;

    return Semantics(
      button: true,
      label:
          count > 0
              ? context.s.fmt('brand.notificationsUnread', {'count': count})
              : context.s['settings.notifications'],
      child: ExcludeSemantics(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            _HeaderIconButton(icon: 'assets/icons/bell.svg', onTap: onTap),
            if (count > 0)
              // IgnorePointer: the badge paints over the button's corner;
              // taps on it must still reach the button underneath.
              PositionedDirectional(
                top: 5,
                end: 5,
                child: IgnorePointer(
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 17,
                      minHeight: 17,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: colors.urgent,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: colors.surface, width: 1.5),
                    ),
                    child: Center(
                      child: Text(
                        count > 9 ? '9+' : '$count',
                        style: TextStyle(
                          color: colors.onPrimary,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Round glass header button: the drawn circle is 42px, but the hit area
/// is a 52px box around it, so taps landing just outside the glyphs (or
/// the circle) still activate it.
class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({required this.icon, required this.onTap});

  final String icon;
  final VoidCallback onTap;

  static const double _hitSize = 52;
  static const double _circleSize = 42;
  static const double _iconSize = 19;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final brightness = Theme.of(context).brightness;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: _hitSize,
          height: _hitSize,
          child: Center(
            child: Container(
              width: _circleSize,
              height: _circleSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.glassMedium,
                boxShadow: AppShadows.soft(brightness),
              ),
              child: Center(
                child: SvgPicture.asset(
                  icon,
                  width: _iconSize,
                  height: _iconSize,
                  colorFilter: ColorFilter.mode(
                    colors.textPrimary,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
