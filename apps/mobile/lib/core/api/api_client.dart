import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'api_config.dart';
import 'api_exception.dart';

/// One dio for the whole app.
///
/// - The access token lives **in memory only**, like the web client: it is
///   short-lived and re-obtained with `POST /auth/refresh`.
/// - The refresh token is an httpOnly cookie the backend scopes to `/auth`.
///   [PersistCookieJar] keeps it on disk so a killed app signs back in on the
///   next launch, and forwards it only to `/auth/*` (cookie path matching).
/// - A 401 triggers **one** refresh, shared by every request that hit it, then
///   the original requests are replayed.
class ApiClient {
  ApiClient._(this.dio);

  final Dio dio;

  String? _accessToken;
  Future<bool>? _refreshing;

  bool get isSignedIn => _accessToken != null;

  static Future<ApiClient> create({
    String? baseUrl,
    String? cookieDirectory,
  }) async {
    final root =
        cookieDirectory ?? (await getApplicationSupportDirectory()).path;
    final jar = PersistCookieJar(
      ignoreExpires: false,
      storage: FileStorage('$root/cookies'),
    );

    final dio = Dio(
      BaseOptions(
        baseUrl: _normalize(baseUrl ?? ApiConfig.baseUrl),
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 25),
        headers: const {'accept': 'application/json'},
      ),
    );

    final client = ApiClient._(dio);
    dio.interceptors.add(CookieManager(jar));
    dio.interceptors.add(client._authInterceptor());
    return client;
  }

  static String _normalize(String url) => url.replaceFirst(RegExp(r'/+$'), '');

  InterceptorsWrapper _authInterceptor() => InterceptorsWrapper(
    onRequest: (options, handler) {
      final token = _accessToken;
      if (token != null && options.headers['authorization'] == null) {
        options.headers['authorization'] = 'Bearer $token';
      }
      handler.next(options);
    },
    onError: (error, handler) async {
      final request = error.requestOptions;
      final expired = error.response?.statusCode == 401;
      final retried = request.extra['retried'] == true;

      if (expired && !retried && !_isAuthPath(request.path)) {
        final refreshed = await _refresh();
        if (refreshed) {
          try {
            request.extra['retried'] = true;
            handler.resolve(await dio.fetch<dynamic>(request));
            return;
          } on DioException catch (retryError) {
            handler.next(retryError);
            return;
          }
        }
      }
      handler.next(error);
    },
  );

  bool _isAuthPath(String path) => path.startsWith('/auth');

  /// Several requests can hit 401 at once; they all wait on the same refresh.
  Future<bool> _refresh() {
    final inFlight = _refreshing;
    if (inFlight != null) return inFlight;
    final future = _refreshOnce();
    _refreshing = future;
    return future.whenComplete(() => _refreshing = null);
  }

  Future<bool> _refreshOnce() async {
    try {
      final response = await dio.post<dynamic>('/auth/refresh');
      final data = response.data;
      final token = data is Map ? data['accessToken'] : null;
      if (token is String && token.isNotEmpty) {
        _accessToken = token;
        return true;
      }
    } on DioException catch (error) {
      debugPrint('refresh refused: ${error.response?.statusCode}');
      if (error.response?.statusCode == 401) _accessToken = null;
    }
    return false;
  }

  /// Called after a successful login. The refresh cookie is already stored by
  /// the cookie manager.
  void adoptSession(String? accessToken) => _accessToken = accessToken;

  /// Drops the in-memory token; the caller also calls `POST /auth/logout` so
  /// the server revokes the cookie.
  void forgetSession() => _accessToken = null;

  /// Tries to turn the stored refresh cookie into a new access token.
  Future<bool> restoreSession() => _refresh();

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? query,
  }) => _send(() => dio.get<dynamic>(path, queryParameters: _clean(query)));

  Future<Map<String, dynamic>> postJson(String path, {Object? body}) =>
      _send(() => dio.post<dynamic>(path, data: body));

  /// Multipart (photos): the file goes as a real upload, not base64.
  Future<Map<String, dynamic>> postForm(String path, FormData form) =>
      _send(() => dio.post<dynamic>(path, data: form));

  Future<Map<String, dynamic>> patchJson(String path, {Object? body}) =>
      _send(() => dio.patch<dynamic>(path, data: body));

  Future<Map<String, dynamic>> putJson(String path, {Object? body}) =>
      _send(() => dio.put<dynamic>(path, data: body));

  Future<void> delete(String path) => _send(() => dio.delete<dynamic>(path));

  /// Fire-and-forget calls that answer 204 No Content: the body (empty) is
  /// ignored instead of being parsed as JSON.
  Future<void> patchVoid(String path) =>
      _sendVoid(() => dio.patch<dynamic>(path));

  Future<void> postVoid(String path) =>
      _sendVoid(() => dio.post<dynamic>(path));

  Future<void> _sendVoid(Future<Response<dynamic>> Function() call) async {
    try {
      await call();
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status != null && status >= 400) {
        throw ApiException.fromResponse(status, error.response?.data);
      }
      throw ApiException(
        status: 0,
        code: 'NETWORK_ERROR',
        message: _networkMessage(error),
      );
    }
  }

  Future<Map<String, dynamic>> _send(
    Future<Response<dynamic>> Function() call,
  ) async {
    try {
      return _asMap((await call()).data);
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status != null && status >= 400) {
        throw ApiException.fromResponse(status, error.response?.data);
      }
      throw ApiException(
        status: 0,
        code: 'NETWORK_ERROR',
        message: _networkMessage(error),
      );
    } on FormatException catch (error) {
      throw ApiException(
        status: 0,
        code: 'BAD_RESPONSE',
        message: 'Réponse inattendue du serveur : ${error.message}',
      );
    }
  }

  static Map<String, dynamic> _asMap(Object? data) {
    if (data == null) return const {};
    if (data is String && data.trim().isEmpty) return const {};
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    throw const FormatException('expected a JSON object');
  }

  static Map<String, dynamic> _clean(Map<String, dynamic>? query) => {
    if (query != null)
      for (final entry in query.entries)
        if (entry.value != null) entry.key: entry.value,
  };

  static String _networkMessage(DioException error) => switch (error.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType
        .receiveTimeout => 'Le serveur met trop de temps à répondre.',
    DioExceptionType.connectionError =>
      'Impossible de joindre le serveur. Vérifie qu\'il tourne et l\'adresse API.',
    _ => 'Erreur réseau : ${error.message ?? error.type.name}',
  };
}
