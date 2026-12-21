import '../errors/app_error.dart';

/// Result of a single API call. No exceptions escape the API layer.
sealed class ApiResult<T> {
  const ApiResult();
  bool get isSuccess => this is ApiSuccess<T>;
  bool get isFailure => this is ApiFailure<T>;

  T? get dataOrNull => switch (this) {
        ApiSuccess<T>(:final data) => data,
        ApiFailure<T>() => null,
      };

  AppError? get errorOrNull => switch (this) {
        ApiSuccess<T>() => null,
        ApiFailure<T>(:final error) => error,
      };
}

final class ApiSuccess<T> extends ApiResult<T> {
  const ApiSuccess(this.data, {this.statusCode = 200});
  final T data;
  final int statusCode;
}

final class ApiFailure<T> extends ApiResult<T> {
  const ApiFailure(this.error);
  final AppError error;
}

/// Tolerant pagination envelope. The backend has three shapes
/// (API_INTEGRATION.md §2.2); all parse into this one type.
class Paged<T> {
  const Paged({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
    required this.totalPages,
    required this.hasNext,
    required this.hasPrevious,
  });

  final List<T> items;
  final int total;
  final int page;
  final int pageSize;
  final int totalPages;
  final bool hasNext;
  final bool hasPrevious;

  static Paged<T> empty<T>() => Paged<T>(
        items: const [],
        total: 0,
        page: 1,
        pageSize: 20,
        totalPages: 0,
        hasNext: false,
        hasPrevious: false,
      );

  static Paged<T> fromJson<T>(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) parse,
  ) {
    final raw = (json['items'] as List<dynamic>? ?? const []);
    final items = raw
        .whereType<Map>()
        .map((e) => parse(Map<String, dynamic>.from(e)))
        .toList(growable: false);
    final total = (json['total'] as num?)?.toInt() ?? items.length;
    final page = (json['page'] as num?)?.toInt() ?? 1;
    final pageSize = (json['page_size'] as num?)?.toInt() ?? (items.isEmpty ? 20 : items.length);
    final totalPages = (json['total_pages'] as num?)?.toInt() ??
        (pageSize == 0 ? 0 : (total / pageSize).ceil());
    final hasNext = json['has_next'] as bool? ?? (page * pageSize < total);
    final hasPrevious = json['has_previous'] as bool? ?? (page > 1);
    return Paged<T>(
      items: items,
      total: total,
      page: page,
      pageSize: pageSize,
      totalPages: totalPages,
      hasNext: hasNext,
      hasPrevious: hasPrevious,
    );
  }
}

/// Parses an unpaginated bare JSON array.
List<T> parseList<T>(dynamic data, T Function(Map<String, dynamic>) parse) {
  if (data is! List) return const [];
  return data
      .whereType<Map>()
      .map((e) => parse(Map<String, dynamic>.from(e)))
      .toList(growable: false);
}
