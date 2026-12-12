import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_config.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/i18n/app_strings.dart';
import '../../../core/i18n/locale_provider.dart';
import '../../../core/theme/theme_mode_provider.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/providers.dart';

/// Paramètres tab entry (`/parametres`): the account, the appearance, and what
/// the app is talking to. Sign-in and sign-up live on their own pages.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const String _version = '1.0.0 (1)';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final auth = ref.watch(authControllerProvider);
    final themeMode = ref.watch(themeModeProvider);
    final apiOn = ref.watch(authRepositoryProvider) != null;
    final s = ref.watch(appStringsProvider);
    final locale = ref.watch(localeProvider);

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
                    tooltip: s['common.back'],
                  ),
                  const SizedBox(width: 4),
                  Text(
                    s['settings.title'],
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _AccountCard(auth: auth, apiOn: apiOn, strings: s),
              const SizedBox(height: 24),
              _SectionLabel(s['settings.appearance']),
              _Group(
                children: [
                  _ThemeRow(
                    strings: s,
                    mode: themeMode,
                    onSelect: ref.read(themeModeProvider.notifier).select,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _SectionLabel(s['settings.language']),
              _Group(
                children: [
                  _LanguageRow(
                    strings: s,
                    locale: locale,
                    onSelect: ref.read(localeProvider.notifier).select,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _SectionLabel(s['settings.appSection']),
              _Group(
                children: [
                  _ActionRow(
                    icon: 'bell.svg',
                    label: s['settings.notifications'],
                    onTap: () => context.push(AppRoutes.notifications),
                  ),
                  const _Divider(),
                  _InfoRow(
                    icon: 'settings.svg',
                    title: s['settings.version'],
                    value: _version,
                  ),
                  const _Divider(),
                  _InfoRow(
                    icon: 'pin.svg',
                    title: s['settings.data'],
                    value:
                        ApiConfig.enabled
                            ? 'API · ${Uri.tryParse(ApiConfig.baseUrl)?.host ?? ApiConfig.baseUrl}'
                            : s['settings.demoData'],
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _SectionLabel(s['settings.about']),
              _Group(children: [_AboutRow(strings: s)]),
              const SizedBox(height: 28),
              Center(
                child: Text(
                  s['settings.footer'],
                  style: TextStyle(color: colors.textMuted, fontSize: 12),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountCard extends ConsumerWidget {
  const _AccountCard({
    required this.auth,
    required this.apiOn,
    required this.strings,
  });

  final AuthState auth;
  final bool apiOn;
  final AppStrings strings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final user = auth.user;
    final s = strings;

    if (user == null) {
      return _Group(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s['settings.notConnected'],
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  apiOn
                      ? s['settings.notConnectedApi']
                      : s['settings.notConnectedDemo'],
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
                if (apiOn) ...[
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: s['settings.login'],
                    onPressed: () => context.push(AppRoutes.login),
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: () => context.push(AppRoutes.register),
                    child: Text(s['settings.createAccount']),
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    }

    return _Group(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 2),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: colors.primaryContainer,
                child: Text(
                  user.initial,
                  style: TextStyle(
                    color: colors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 19,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      user.email ?? user.phone ?? '',
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              _RoleBadge(user: user, strings: s),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const _Divider(),
        _ActionRow(
          icon: 'lock.svg',
          label: auth.busy ? s['settings.loggingOut'] : s['settings.logout'],
          danger: true,
          onTap: auth.busy ? null : () => _confirmLogout(context, ref),
        ),
      ],
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final colors = context.colors;
    final s = ref.read(appStringsProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialog) => AlertDialog(
            title: Text(s['settings.logoutTitle']),
            content: Text(s['settings.logoutBody']),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialog).pop(false),
                child: Text(s['common.cancel']),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: colors.urgent),
                onPressed: () => Navigator.of(dialog).pop(true),
                child: Text(s['settings.logout']),
              ),
            ],
          ),
    );
    if (confirmed == true) {
      await ref.read(authControllerProvider.notifier).logout();
    }
  }
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.user, required this.strings});

  final AuthUser user;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        user.roleLabelFor(strings),
        style: TextStyle(
          color: colors.primary,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ThemeRow extends StatelessWidget {
  const _ThemeRow({
    required this.strings,
    required this.mode,
    required this.onSelect,
  });

  final AppStrings strings;
  final ThemeMode mode;
  final ValueChanged<ThemeMode> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final s = strings;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 2, 4, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _IconBubble(icon: 'sliders.svg'),
              const SizedBox(width: 12),
              Text(
                s['settings.theme'],
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final choice in [
                (ThemeMode.system, s['theme.system']),
                (ThemeMode.light, s['theme.light']),
                (ThemeMode.dark, s['theme.dark']),
              ]) ...[
                Expanded(
                  child: _ThemeChoice(
                    label: choice.$2,
                    selected: mode == choice.$1,
                    onTap: () => onSelect(choice.$1),
                  ),
                ),
                if (choice.$1 != ThemeMode.dark) const SizedBox(width: 8),
              ],
            ],
          ),
        ],
      ),
    );
  }
}


class _LanguageRow extends StatelessWidget {
  const _LanguageRow({
    required this.strings,
    required this.locale,
    required this.onSelect,
  });

  final AppStrings strings;
  final AppLocale locale;
  final ValueChanged<AppLocale> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final s = strings;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 2, 4, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _IconBubble(icon: 'sliders.svg'),
              const SizedBox(width: 12),
              Text(
                s['settings.language'],
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final choice in [
                (AppLocale.fr, s['language.fr']),
                (AppLocale.en, s['language.en']),
              ]) ...[
                Expanded(
                  child: _ThemeChoice(
                    label: choice.$2,
                    selected: locale == choice.$1,
                    onTap: () => onSelect(choice.$1),
                  ),
                ),
                if (choice.$1 != AppLocale.en) const SizedBox(width: 8),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ThemeChoice extends StatelessWidget {
  const _ThemeChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? colors.primary : colors.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? colors.primary : colors.outline),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? colors.onPrimary : colors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  final String icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        _IconBubble(icon: icon),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: TextStyle(color: colors.textPrimary, fontSize: 15),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(color: colors.textTertiary, fontSize: 13),
          ),
        ),
      ],
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.label,
    this.onTap,
    this.danger = false,
  });

  final String icon;
  final String label;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tint = danger ? colors.urgent : colors.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: SvgPicture.asset(
                  'assets/icons/$icon',
                  width: 17,
                  height: 17,
                  colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: danger ? colors.urgent : colors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (!danger)
              SvgPicture.asset(
                'assets/icons/chevron.svg',
                width: 14,
                height: 14,
                colorFilter: ColorFilter.mode(
                  colors.textMuted,
                  BlendMode.srcIn,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AboutRow extends StatelessWidget {
  const _AboutRow({required this.strings});

  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _IconBubble(icon: 'paw-print.svg'),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            strings['settings.aboutText'],
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}

class _IconBubble extends StatelessWidget {
  const _IconBubble({required this.icon});

  final String icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: colors.surfaceVariant,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Center(
        child: SvgPicture.asset(
          'assets/icons/$icon',
          width: 17,
          height: 17,
          colorFilter: ColorFilter.mode(colors.textSecondary, BlendMode.srcIn),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: context.colors.textTertiary,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.glass,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Container(height: 1, color: context.colors.divider),
    );
  }
}
