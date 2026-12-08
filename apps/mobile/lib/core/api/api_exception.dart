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

  factory ApiException.fromResponse(int status, Object? body) {
    var code = 'HTTP_$status';
    var message = 'Erreur réseau ($status).';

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
