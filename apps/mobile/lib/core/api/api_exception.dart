import '../i18n/app_strings.dart';

/// The API's error envelope: `{ statusCode, message, code }`

/// (`apps/backend/src/common/filters/http-exception.filter.ts`).
class ApiException implements Exception {
  const ApiException({
    required this.status,
    required this.code,
    required this.message,
  });

  /// 0 means the request never reached the server (network, DNS, timeout).
  final int status;
  final String code;
  final String message;

  bool get isUnauthorized => status == 401;

  /// The message to show for this [code] in [strings]' language.
  ///
  /// Known backend codes have their own translated line; anything else
  /// falls back to a generic text by status family, and only an unmapped
  /// status keeps the server's own wording. This is what lets the UI stay
  /// fully localized while the API keeps answering in French.
  String localized(AppStrings strings) {
    final byCode = 'error.code.$code';
    if (strings.has(byCode)) return strings[byCode];
    if (status == 0) return strings['error.network'];
    if (status == 401) return strings['error.unauthorized'];
    if (status == 400) return strings['error.badRequest'];
    if (status == 403) return strings['error.forbidden'];
    if (status == 404) return strings['error.notFound'];
    if (status == 409) return strings['error.conflict'];
    if (status == 429) return strings['error.rateLimited'];
    if (status >= 500) return strings['error.server'];
    return message;
  }

  factory ApiException.fromResponse(int status, Object? body) {
    var code = 'HTTP_$status';
    var message = 'Network error ($status).';

    if (body is Map) {
      final rawCode = body['code'];
      if (rawCode is String && rawCode.isNotEmpty) code = rawCode;

      final rawMessage = body['message'];
      if (rawMessage is String && rawMessage.isNotEmpty) {
        message = rawMessage;
      } else if (rawMessage is List) {
        final parts = rawMessage.whereType<String>();
        if (parts.isNotEmpty) message = parts.join(' ');
      }
    }

    return ApiException(status: status, code: code, message: message);
  }

  @override
  String toString() => 'ApiException($status $code): $message';
}
