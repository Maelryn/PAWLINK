import 'package:flutter_test/flutter_test.dart';
import 'package:pawlink/core/api/api_exception.dart';
import 'package:pawlink/core/api/paginated.dart';

void main() {
  group('ApiException', () {
    test('reads the API envelope', () {
      final error = ApiException.fromResponse(403, {
        'statusCode': 403,
        'message': 'Accès refusé.',
        'code': 'AUTH_FORBIDDEN',
      });

      expect(error.status, 403);
      expect(error.code, 'AUTH_FORBIDDEN');
      expect(error.message, 'Accès refusé.');
      expect(error.isUnauthorized, isFalse);
    });

    test('joins validation messages and keeps a fallback code', () {
      final error = ApiException.fromResponse(400, {
        'statusCode': 400,
        'message': ['title must be shorter', 'species must be valid'],
      });

      expect(error.code, 'HTTP_400');
      expect(error.message, 'title must be shorter species must be valid');
    });

    test('survives an empty or non-JSON body', () {
      final error = ApiException.fromResponse(502, null);

      expect(error.status, 502);
      expect(error.code, 'HTTP_502');
      expect(error.message, isNotEmpty);
    });
  });

  group('Paginated', () {
    test('reads items and the envelope', () {
      final page = Paginated.fromJson({
        'items': [
          {'id': 'a'},
          {'id': 'b'},
        ],
        'total': 27,
        'page': 1,
        'pageSize': 2,
      }, (json) => json['id'] as String);

      expect(page.items, ['a', 'b']);
      expect(page.total, 27);
      expect(page.hasMore, isTrue);
    });

    test('tolerates a missing envelope and skips non-object items', () {
      final page = Paginated.fromJson({
        'items': [1, {'id': 'a'}, null],
      }, (json) => json['id'] as String);

      expect(page.items, ['a']);
      expect(page.total, 0);
      expect(page.page, 1);
      expect(page.hasMore, isFalse);
    });
  });
}
