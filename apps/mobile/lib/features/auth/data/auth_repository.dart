import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import 'auth_models.dart';
import '../../../core/i18n/app_strings.dart';

/// Sign in, sign up and the session that survives a restart.
abstract interface class AuthRepository {
  /// API: POST /auth/login — access token + refresh cookie.
  Future<AuthUser> login({required String email, required String password});

  /// API: POST /auth/register — creates an unverified account and sends a code.
  Future<OtpSent> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  });

  /// API: POST /auth/verify-phone — confirms the code and opens the session.
  Future<AuthUser> verifyPhone({required String phone, required String code});

  /// API: POST /auth/resend-code.
  Future<OtpSent> resendCode(String phone);

  /// Trades the stored refresh cookie for a session. Null when there is none.
  Future<AuthUser?> restore();

  /// API: POST /auth/logout — revokes the cookie server-side.
  Future<void> logout();
}

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._client, this._strings);

  final ApiClient _client;
  final AppStrings _strings;

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    final json = await _client.postJson(
      '/auth/login',
      body: {'email': email.trim(), 'password': password},
    );
    return _adopt(json);
  }

  @override
  Future<OtpSent> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final json = await _client.postJson(
      '/auth/register',
      body: {
        'name': name.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'password': password,
      },
    );
    return OtpSent.fromJson(json);
  }

  @override
  Future<AuthUser> verifyPhone({
    required String phone,
    required String code,
  }) async {
    final json = await _client.postJson(
      '/auth/verify-phone',
      body: {'phone': phone.trim(), 'code': code.trim()},
    );
    return _adopt(json);
  }

  @override
  Future<OtpSent> resendCode(String phone) async {
    final json = await _client.postJson(
      '/auth/resend-code',
      body: {'phone': phone.trim()},
    );
    return OtpSent.fromJson(json);
  }

  @override
  Future<AuthUser?> restore() async {
    if (!await _client.restoreSession()) return null;
    try {
      return AuthUser.fromJson(await _client.getJson('/me'));
    } on ApiException {
      _client.forgetSession();
      return null;
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _client.postJson('/auth/logout');
    } on ApiException {
      // The cookie may already be dead: the local session still has to go.
    }
    _client.forgetSession();
  }

  /// Stores the access token (in memory) and reads the user from the body.
  AuthUser _adopt(Map<String, dynamic> json) {
    final token = json['accessToken'];
    if (token is! String || token.isEmpty) {
      throw ApiException(
        status: 0,
        code: 'BAD_RESPONSE',
        message: _strings['error.badResponse'],
      );
    }
    _client.adoptSession(token);
    final user = AuthUser.fromJson(json['user']);
    if (user == null) {
      throw ApiException(
        status: 0,
        code: 'BAD_RESPONSE',
        message: _strings['error.missingProfile'],
      );
    }
    return user;
  }
}
