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
    final pageSize = (json['page_size'] as num?)?.toInt() ??
        (items.isEmpty ? 20 : items.length);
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

/// Backend page-size cap (`PaginationParams.max_page_size` /
/// `StandardResultsSetPagination.max_page_size`).
const int maxPageSize = 100;

/// Clamps a requested page size to what the backend will actually serve,
/// so callers never silently lose the rows past the cap.
int clampPageSize(int pageSize) =>
    pageSize < 1 ? 1 : (pageSize > maxPageSize ? maxPageSize : pageSize);

/// Fetches every page from [startPage] onward and combines them into one
/// [Paged], for lists the UI expects in full (project nodes/milestones,
/// contact detail sections). Stops on the first failure, on
/// `has_next == false`, on an empty page, or once [Paged.total] rows
/// have been collected — whichever comes first.
Future<ApiResult<Paged<T>>> fetchAllPages<T>(
  Future<ApiResult<Paged<T>>> Function(int page) fetchPage, {
  int startPage = 1,
}) async {
  final items = <T>[];
  var page = startPage < 1 ? 1 : startPage;
  var total = 0;
  var pageSize = maxPageSize;
  var totalPages = 0;
  while (true) {
    final result = await fetchPage(page);
    switch (result) {
      case ApiFailure<Paged<T>>(:final error):
        return ApiFailure<Paged<T>>(error);
      case ApiSuccess<Paged<T>>(:final data):
        items.addAll(data.items);
        total = data.total;
        pageSize = data.pageSize;
        totalPages = data.totalPages;
        if (!data.hasNext || data.items.isEmpty || items.length >= total) {
          return ApiSuccess<Paged<T>>(
            Paged<T>(
              items: items.toList(growable: false),
              total: total < items.length ? items.length : total,
              page: startPage < 1 ? 1 : startPage,
              pageSize: pageSize,
              totalPages: totalPages,
              hasNext: false,
              hasPrevious: startPage > 1,
            ),
          );
        }
        page++;
    }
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
