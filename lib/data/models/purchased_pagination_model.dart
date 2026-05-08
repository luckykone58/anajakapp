class PurchasedPagination {
  const PurchasedPagination({
    required this.currentPage,
    required this.perPage,
    required this.totalPages,
    required this.totalItems,
    required this.hasMore,
  });

  final int currentPage;
  final int perPage;
  final int totalPages;
  final int totalItems;
  final bool hasMore;

  int get nextPage => currentPage + 1;

  factory PurchasedPagination.fromJson(Map<String, dynamic> json) {
    return PurchasedPagination(
      currentPage: _parseInt(json['current_page'], fallback: 1),
      perPage: _parseInt(json['per_page'], fallback: 10),
      totalPages: _parseInt(json['total_pages'], fallback: 1),
      totalItems: _parseInt(json['total_items'], fallback: 0),
      hasMore: _parseBool(json['has_more']),
    );
  }

  factory PurchasedPagination.fromItems({
    required int itemCount,
    int currentPage = 1,
    int perPage = 10,
  }) {
    return PurchasedPagination(
      currentPage: currentPage,
      perPage: perPage,
      totalPages: currentPage,
      totalItems: itemCount,
      hasMore: itemCount >= perPage,
    );
  }
}

int _parseInt(dynamic value, {required int fallback}) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

bool _parseBool(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  final s = value?.toString().toLowerCase();
  return s == '1' || s == 'true';
}
