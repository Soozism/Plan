import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_result.dart';
import '../../../core/config/env.dart';
import '../../../core/di/providers.dart';
import '../domain/search_result.dart';

final searchRepositoryProvider = Provider<SearchRepository>(
  (ref) => SearchRepository(ref.watch(apiClientProvider)),
);

class SearchRepository {
  SearchRepository(this._api);
  final ApiClient _api;

  Future<ApiResult<SearchResults>> search(
    String query, {
    List<String> types = const [
      'task',
      'project',
      'contact',
      'note',
      'goal',
      'habit',
      'finance',
      'event',
      'attachment',
      'interaction',
      'area',
    ],
    int page = 1,
    int pageSize = 20,
  }) =>
      _api.get<SearchResults>(
        ApiPaths.search,
        query: {
          'q': query.trim(),
          if (types.isNotEmpty) 'types': types.join(','),
          'page': page,
          'page_size': pageSize,
        },
        decode: SearchResults.fromData,
      );
}
