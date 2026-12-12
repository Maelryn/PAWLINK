import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/api/api_client.dart';
import 'core/i18n/locale_provider.dart';
import 'core/api/api_config.dart';
import 'core/api/api_providers.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Demo mode unless the build was given an API URL: the fake repositories
  // stay the default so the app never needs a server to start.
  final ApiClient? api = ApiConfig.enabled ? await ApiClient.create() : null;

  // The appearance picked in Paramètres, read before the first frame so the
  // app opens in the right theme instead of flashing the system one.
  final savedTheme = await restoreThemeMode();
  final savedLocale = await restoreLocale();

  runApp(
    ProviderScope(
      overrides: [
        if (api != null) apiClientProvider.overrideWithValue(api),
        themeModeProvider.overrideWith(() => ThemeModeNotifier(savedTheme)),
        localeProvider.overrideWith(() => LocaleNotifier(savedLocale)),
      ],
      child: const PawLinkApp(),
    ),
  );
}

class PawLinkApp extends ConsumerWidget {
  const PawLinkApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'PawLink',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ref.watch(themeModeProvider),
      // UI strings come from AppStrings (core/i18n); this keeps the
      // Material/Cupertino system widgets in the same language.
      locale: ref.watch(localeProvider).toLocale,
      supportedLocales: const [Locale('fr'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
