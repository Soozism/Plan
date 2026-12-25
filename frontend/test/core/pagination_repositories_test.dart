import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/core/api/api_client.dart';
import 'package:personal_os/core/storage/token_store.dart';
import 'package:personal_os/features/finance/data/finance_repository.dart';
import 'package:personal_os/features/goals/data/goals_repository.dart';
import 'package:personal_os/features/habits/data/habits_repository.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object body) => ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

Map<String, dynamic> _envelope(List<Map<String, dynamic>> items, int page) => {
      'items': items,
      'total': 3,
      'page': page,
      'page_size': 100,
      'total_pages': 2,
      'has_next': page < 2,
      'has_previous': page > 1,
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<Uri> requested;

  ApiClient clientReturning(Map<String, dynamic> Function(int page) bodyForPage) {
    requested = [];
    final dio = Dio(BaseOptions(baseUrl: 'http://test/api/v1'));
    dio.httpClientAdapter = _FakeAdapter((options) async {
      requested.add(options.uri);
      final page = int.parse(options.uri.queryParameters['page'] ?? '1');
      return _json(bodyForPage(page));
    });
    return ApiClient.create(
      tokens: MemoryTokenStore(),
      onSessionExpired: () async {},
      dio: dio,
      baseUrl: 'http://test/api/v1',
    );
  }

  void expectAllPagesRequested() {
    expect(requested.map((u) => u.queryParameters['page']), ['1', '2']);
    expect(requested.map((u) => u.queryParameters['page_size']), ['100', '100']);
  }

  test('listGoals fetches every page with page_size instead of truncating at 20', () async {
    final repo = GoalsRepository(clientReturning(
      (page) => _envelope([
        {'id': 'g$page', 'title': 'Goal $page'},
        if (page == 2) {'id': 'g3', 'title': 'Goal 3'},
      ], page),
    ));
    final result = await repo.listGoals(const GoalsQuery());
    expect(result.isSuccess, isTrue);
    expect(result.dataOrNull?.items.map((g) => g.id), ['g1', 'g2', 'g3']);
    expectAllPagesRequested();
  });

  test('listHabits fetches every page with page_size', () async {
    final repo = HabitsRepository(clientReturning(
      (page) => _envelope([
        {'id': 'h$page', 'title': 'Habit $page'},
        if (page == 2) {'id': 'h3', 'title': 'Habit 3'},
      ], page),
    ));
    final result = await repo.listHabits();
    expect(result.isSuccess, isTrue);
    expect(result.dataOrNull?.items.map((h) => h.id), ['h1', 'h2', 'h3']);
    expectAllPagesRequested();
  });

  test('finance listAccounts fetches every page with page_size', () async {
    final repo = FinanceRepository(clientReturning(
      (page) => _envelope([
        {'id': 'a$page', 'name': 'Account $page', 'currency_code': 'IRR'},
        if (page == 2) {'id': 'a3', 'name': 'Account 3', 'currency_code': 'IRR'},
      ], page),
    ));
    final result = await repo.listAccounts();
    expect(result.isSuccess, isTrue);
    expect(result.dataOrNull?.map((a) => a.id), ['a1', 'a2', 'a3']);
    expectAllPagesRequested();
  });
}
