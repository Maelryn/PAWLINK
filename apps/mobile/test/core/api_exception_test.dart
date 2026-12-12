import 'package:flutter_test/flutter_test.dart';
import 'package:pawlink/core/api/api_exception.dart';
import 'package:pawlink/core/i18n/app_strings.dart';
import 'package:pawlink/core/i18n/locale_provider.dart';

void main() {
  final fr = stringsForLocale(AppLocale.fr);
  final en = stringsForLocale(AppLocale.en);

  test('a known code wins over the server wording, in both locales', () {
    const error = ApiException(
      status: 401,
      code: 'AUTH_INVALID_CREDENTIALS',
      message: 'E-mail ou mot de passe incorrect.',
    );
    expect(error.localized(en), 'Incorrect email or password.');
    expect(error.localized(fr), 'E-mail ou mot de passe incorrect.');
  });

  test('network failures map by status 0', () {
    const error = ApiException(
      status: 0,
      code: 'NETWORK_ERROR',
      message: 'technical detail',
    );
    expect(error.localized(en), en['error.network']);
    expect(error.localized(fr), fr['error.network']);
  });

  test('unknown codes fall back to generic text by status', () {
    const server = ApiException(
      status: 500,
      code: 'HTTP_500',
      message: 'stack trace',
    );
    expect(server.localized(en), en['error.server']);

    const badRequest = ApiException(
      status: 400,
      code: 'VALIDATION_ERROR',
      message: 'title must be shorter',
    );
    expect(badRequest.localized(en), en['error.badRequest']);
    expect(badRequest.localized(fr), fr['error.badRequest']);
  });

  test('an unmapped status keeps the server message as last resort', () {
    const error = ApiException(
      status: 418,
      code: 'TEAPOT',
      message: 'server words',
    );
    expect(error.localized(en), 'server words');
  });
}
