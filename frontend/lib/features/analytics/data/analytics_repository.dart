import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_result.dart';
import '../../../core/config/env.dart';
import '../../../core/di/providers.dart';
import '../../../core/utils/parsing.dart';
import '../domain/analytics.dart';

final analyticsRepositoryProvider = Provider<AnalyticsRepository>(
  (ref) => AnalyticsRepository(ref.watch(apiClientProvider)),
);

/// BR-07 `GET /analytics/dashboard/?date=`,
/// BR-10 `GET /analytics/insights/?from=&to=`.
class AnalyticsRepository {
  AnalyticsRepository(this._api);
  final ApiClient _api;

  Future<ApiResult<DashboardData>> dashboard({DateTime? date}) =>
      _api.get<DashboardData>(
        ApiPaths.analyticsDashboard,
        query: {if (date != null) 'date': formatApiDate(date)},
        decode: DashboardData.fromData,
      );

  Future<ApiResult<InsightsData>> insights({DateTime? from, DateTime? to}) =>
      _api.get<InsightsData>(
        ApiPaths.analyticsInsights,
        query: {
          if (from != null) 'from': formatApiDate(from),
          if (to != null) 'to': formatApiDate(to),
        },
        decode: InsightsData.fromData,
      );
}
