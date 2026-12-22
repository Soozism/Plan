import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/core/api/api_result.dart';
import 'package:personal_os/core/errors/app_error.dart';

void main() {
  int parseId(Map<String, dynamic> json) => json['id'] as int;

  group('Paged.fromJson', () {
    test('P1: full envelope with flags', () {
      final paged = Paged.fromJson<int>({
        'items': [
          {'id': 1},
          {'id': 2},
        ],
        'total': 5,
        'page': 2,
        'page_size': 2,
        'total_pages': 3,
        'has_next': true,
        'has_previous': true,
      }, parseId);

      expect(paged.items, [1, 2]);
      expect(paged.total, 5);
      expect(paged.page, 2);
      expect(paged.hasNext, isTrue);
      expect(paged.hasPrevious, isTrue);
    });

    test('P2: flags absent are derived from page math', () {
      final last = Paged.fromJson<int>({
        'items': [
          {'id': 3},
        ],
        'total': 3,
        'page': 2,
        'page_size': 2,
        'total_pages': 2,
      }, parseId);
      expect(last.hasNext, isFalse);
      expect(last.hasPrevious, isTrue);

      final first = Paged.fromJson<int>({
        'items': [
          {'id': 1},
        ],
        'total': 3,
        'page': 1,
        'page_size': 2,
      }, parseId);
      expect(first.hasNext, isTrue);
      expect(first.hasPrevious, isFalse);
    });

    test('P3: items + total only falls back to sensible defaults', () {
      final paged = Paged.fromJson<int>({
        'items': [
          {'id': 7},
        ],
        'total': 1,
      }, parseId);
      expect(paged.items, [7]);
      expect(paged.total, 1);
      expect(paged.page, 1);
      expect(paged.hasNext, isFalse);
    });

    test('empty envelope and non-map rows are tolerated', () {
      final paged = Paged.fromJson<int>({
        'items': [
          null,
          'garbage',
          {'id': 9},
        ],
      }, parseId);
      expect(paged.items, [9]);
      expect(paged.total, 1);
    });
  });

  group('fetchAllPages', () {
    Paged<int> page(List<int> items, {required bool hasNext, int total = 5}) => Paged<int>(
          items: items,
          total: total,
          page: 1,
          pageSize: 2,
          totalPages: 3,
          hasNext: hasNext,
          hasPrevious: false,
        );

    test('combines every page until has_next is false', () async {
      final requested = <int>[];
      final result = await fetchAllPages<int>((p) async {
        requested.add(p);
        return ApiSuccess(page([p * 2 - 1, p * 2], hasNext: p < 3));
      });
      expect(requested, [1, 2, 3]);
      expect(result.dataOrNull?.items, [1, 2, 3, 4, 5, 6]);
      expect(result.dataOrNull?.hasNext, isFalse);
    });

    test('stops at total even if has_next stays true', () async {
      var calls = 0;
      final result = await fetchAllPages<int>((p) async {
        calls++;
        return ApiSuccess(page([1, 2, 3, 4, 5], hasNext: true));
      });
      expect(calls, 1);
      expect(result.dataOrNull?.items, [1, 2, 3, 4, 5]);
    });

    test('propagates the first failure', () async {
      final result = await fetchAllPages<int>((p) async {
        if (p == 1) return ApiSuccess(page([1, 2], hasNext: true));
        return const ApiFailure(NetworkError());
      });
      expect(result.isFailure, isTrue);
      expect(result.errorOrNull, isA<NetworkError>());
    });
  });

  test('clampPageSize enforces the backend cap', () {
    expect(clampPageSize(200), maxPageSize);
    expect(clampPageSize(100), 100);
    expect(clampPageSize(20), 20);
    expect(clampPageSize(0), 1);
  });

  test('parseList ignores non-list payloads', () {
    expect(parseList<int>({'detail': 'nope'}, parseId), isEmpty);
    expect(parseList<int>([{'id': 4}], parseId), [4]);
  });

  test('ApiResult helpers expose data/error symmetrically', () {
    const ok = ApiSuccess<int>(5);
    expect(ok.isSuccess, isTrue);
    expect(ok.dataOrNull, 5);
    expect(ok.errorOrNull, isNull);
    const bad = ApiFailure<int>(NetworkError());
    expect(bad.isFailure, isTrue);
    expect(bad.dataOrNull, isNull);
    expect(bad.errorOrNull, isA<NetworkError>());
  });
}
