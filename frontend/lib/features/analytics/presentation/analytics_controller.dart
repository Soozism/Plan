import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_result.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../finance/presentation/finance_controller.dart';
import '../data/analytics_repository.dart';
import '../domain/analytics.dart';

T _unwrap<T>(ApiResult<T> res) => switch (res) {
      ApiSuccess(:final data) => data,
      ApiFailure(:final error) => throw error,
    };

/// BR-07 dashboard aggregate for today.
final dashboardProvider =
    FutureProvider.autoDispose<DashboardData>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(
    await ref.read(analyticsRepositoryProvider).dashboard(date: DateTime.now()),
  );
});

/// BR-10 insights for the range selected on the Insights page (shared
/// with the finance report range picker already on that page).
final analyticsInsightsProvider =
    FutureProvider.autoDispose<InsightsData>((ref) async {
  ref.watch(sessionEpochProvider);
  final range = ref.watch(financeReportRangeProvider);
  return _unwrap(
    await ref
        .read(analyticsRepositoryProvider)
        .insights(from: range.start, to: range.end),
  );
});
