import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_result.dart';
import '../../../core/api/decode_helpers.dart';
import '../../../core/config/env.dart';
import '../../../core/di/providers.dart';
import '../../../core/utils/jalali.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/phase6.dart';

final phase6RepositoryProvider = Provider<Phase6Repository>(
  (ref) => Phase6Repository(ref.watch(apiClientProvider)),
);

T _unwrap<T>(ApiResult<T> res) => switch (res) {
      ApiSuccess(:final data) => data,
      ApiFailure(:final error) => throw error,
    };

/// Phase-6 API (68 export/share, 69 hardening info). Export downloads
/// authenticated bytes; if the server export endpoint is absent the
/// file is assembled in-app from the same authenticated collections
/// and labelled as such. Nullable client only so tests can fake it.
class Phase6Repository {
  Phase6Repository(this._api);

  final ApiClient? _api;
  ApiClient get _client => _api!;

  String _fileName(ExportFormat format) {
    final j = JalaliDate.fromDateTime(DateTime.now());
    final stamp =
        '${j.year}-${j.month.toString().padLeft(2, '0')}-${j.day.toString().padLeft(2, '0')}';
    return 'personal-os-export-$stamp.${format.wire}';
  }

  Future<ApiResult<DataExport>> exportData(ExportFormat format) async {
    final res = await _client.getBytes(
      ApiPaths.coreExport,
      query: {'format': format.wire},
    );
    if (res case ApiSuccess(:final data) when data.isNotEmpty) {
      return ApiSuccess(DataExport(
        bytes: data,
        format: format,
        fileName: _fileName(format),
      ));
    }
    // Fallback assembly from authenticated module collections.
    final modules = <String, String>{
      'tasks': ApiPaths.tasks,
      'projects': ApiPaths.projects,
      'goals': ApiPaths.goals,
      'habits': ApiPaths.habits,
      'notes': ApiPaths.notes,
      'contacts': ApiPaths.contacts,
      'transactions': ApiPaths.financeTransactions,
      'areas': ApiPaths.areas,
    };
    final collected = <String, List<Map<String, dynamic>>>{};
    for (final entry in modules.entries) {
      final r = await _client.get<List<Map<String, dynamic>>>(
        entry.value,
        query: {'page_size': 200},
        decode: mapListFromData,
      );
      collected[entry.key] = switch (r) {
        ApiSuccess(:final data) => data,
        ApiFailure() => const [],
      };
    }
    if (collected.values.every((rows) => rows.isEmpty) &&
        res.errorOrNull != null) {
      return ApiFailure(res.errorOrNull!);
    }
    final text = format == ExportFormat.json
        ? const JsonEncoder.withIndent('  ').convert({
            'exported_at': DateTime.now().toUtc().toIso8601String(),
            'currency': 'IRR',
            ...collected,
          })
        : _toCsv(collected);
    return ApiSuccess(DataExport(
      bytes: utf8.encode(text),
      format: format,
      fileName: _fileName(format),
      clientAssembled: true,
    ));
  }

  String _toCsv(Map<String, List<Map<String, dynamic>>> collected) {
    final buffer =
        StringBuffer('module,id,title,status,amount_irr,created_at\n');
    String cell(Object? v) {
      final s = (v ?? '').toString().replaceAll('"', '""');
      return s.contains(',') || s.contains('\n') ? '"$s"' : s;
    }

    for (final entry in collected.entries) {
      for (final row in entry.value) {
        buffer.writeln([
          cell(entry.key),
          cell(row['id']),
          cell(row['title'] ?? row['name'] ?? row['display_name']),
          cell(row['status']),
          cell(row['amount'] ?? row['balance'] ?? row['current_balance']),
          cell(row['created_at']),
        ].join(','));
      }
    }
    return buffer.toString();
  }

  // -- 68 · Board sharing -------------------------------------------------------

  Future<ApiResult<List<BoardShareLink>>> boardShares(String boardId) =>
      _client.get<List<BoardShareLink>>(
        ApiPaths.relationsBoardShares(boardId),
        decode: (data) => BoardShareLink.listFromData(data, boardId: boardId),
      );

  Future<ApiResult<BoardShareLink>> createBoardShare(String boardId) =>
      _client.post<BoardShareLink>(
        ApiPaths.relationsBoardShares(boardId),
        body: {'read_only': true},
        decode: (data) {
          final map = mapFromData(data);
          final inner = map['share'] ?? map['link'];
          return BoardShareLink.fromJson(
            inner is Map ? Map<String, dynamic>.from(inner) : map,
            boardId: boardId,
          );
        },
      );

  Future<ApiResult<void>> revokeBoardShare(
          String boardId, BoardShareLink share) =>
      _client.delete<void>(
        ApiPaths.relationsBoardShare(boardId, share.id),
        decode: (_) {},
      );

  /// Read-only board behind a share token. Works signed-out when the
  /// backend allows it; the token in the path is the credential.
  Future<ApiResult<SharedBoard>> sharedBoard(String token) =>
      _client.get<SharedBoard>(
        ApiPaths.sharedBoard(token),
        decode: SharedBoard.fromData,
      );

  // -- 69 · Hardening info -------------------------------------------------------

  Future<ApiResult<BackupStatus>> backupStatus() async {
    final res = await _client.get<BackupStatus>(
      ApiPaths.coreBackupStatus,
      decode: BackupStatus.fromData,
    );
    // Honest pending: an absent endpoint means "not reported", shown
    // as such in settings rather than as a green check.
    if (res case ApiFailure()) return const ApiSuccess(BackupStatus());
    return res;
  }

  Future<ApiResult<SecurityStatus>> securityStatus() async {
    final res = await _client.get<SecurityStatus>(
      ApiPaths.coreSecurityStatus,
      decode: SecurityStatus.fromData,
    );
    if (res case ApiFailure()) return const ApiSuccess(SecurityStatus());
    return res;
  }
}

final boardSharesProvider = FutureProvider.autoDispose
    .family<List<BoardShareLink>, String>((ref, boardId) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase6RepositoryProvider).boardShares(boardId));
});

final sharedBoardProvider =
    FutureProvider.autoDispose.family<SharedBoard, String>((ref, token) async {
  return _unwrap(await ref.read(phase6RepositoryProvider).sharedBoard(token));
});

final backupStatusProvider =
    FutureProvider.autoDispose<BackupStatus>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase6RepositoryProvider).backupStatus());
});

final securityStatusProvider =
    FutureProvider.autoDispose<SecurityStatus>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(phase6RepositoryProvider).securityStatus());
});
