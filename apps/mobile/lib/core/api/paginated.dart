/// The API's list envelope: `{ items, total, page, pageSize }`
/// (`apps/backend/src/shared/pagination.ts`).
class Paginated<T> {
  const Paginated({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
  });

  final List<T> items;
  final int total;
  final int page;
  final int pageSize;

  factory Paginated.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) item,
  ) {
    final rawItems = json['items'];
    return Paginated<T>(
      items: rawItems is List
          ? [
              for (final raw in rawItems)
                if (raw is Map) item(Map<String, dynamic>.from(raw)),
            ]
          : const [],
      total: _int(json['total']),
      page: _int(json['page'], fallback: 1),
      pageSize: _int(json['pageSize']),
    );
  }

  bool get hasMore => pageSize > 0 && page * pageSize < total;

  static int _int(Object? value, {int fallback = 0}) => switch (value) {
    final int v => v,
    final num v => v.toInt(),
    _ => fallback,
  };
}
