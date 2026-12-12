import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlink/core/i18n/app_strings.dart';
import 'package:pawlink/core/i18n/locale_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AppStrings dictionaries', () {
    test('fr and en expose exactly the same keys', () {
      expect(kStringsEn.keys.toSet(), kStringsFr.keys.toSet());
    });

    test('no empty values, placeholders match between locales', () {
      final placeholder = RegExp(r'\{(\w+)\}');
      for (final entry in kStringsFr.entries) {
        expect(entry.value.trim(), isNotEmpty, reason: 'fr ${entry.key}');
        final en = kStringsEn[entry.key]!;
        expect(en.trim(), isNotEmpty, reason: 'en ${entry.key}');
        Set<String> varsOf(String v) =>
            placeholder.allMatches(v).map((m) => m.group(1)!).toSet();
        expect(varsOf(en), varsOf(entry.value), reason: 'placeholders ${entry.key}');
      }
    });

    test('lookup returns the locale value and falls back to fr', () {
      final fr = stringsForLocale(AppLocale.fr);
      final en = stringsForLocale(AppLocale.en);
      expect(fr['nav.home'], 'Accueil');
      expect(en['nav.home'], 'Home');
      expect(en['no.such.key'], 'no.such.key');
      expect(en.fmt('relative.minutes', {'count': 5}), '5 min ago');
      expect(fr.fmt('relative.minutes', {'count': 5}), 'il y a 5 min');
    });
  });

  group('LocaleNotifier', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('defaults to fr when nothing was saved', () async {
      expect(await restoreLocale(), isNull);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(localeProvider), AppLocale.fr);
    });

    test('select persists and restore reads it back', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(localeProvider.notifier).select(AppLocale.en);
      expect(container.read(localeProvider), AppLocale.en);
      // The write is unawaited (like ThemeModeNotifier); let it land.
      for (var i = 0; i < 20 && await restoreLocale() != AppLocale.en; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(await restoreLocale(), AppLocale.en);
    });

    test('fromCode tolerates junk', () {
      expect(AppLocale.fromCode('en'), AppLocale.en);
      expect(AppLocale.fromCode('fr'), AppLocale.fr);
      expect(AppLocale.fromCode('ar'), isNull);
      expect(AppLocale.fromCode(null), isNull);
    });
  });
}
