/// Phase-6 domain: data export + read-only board sharing (68) and
/// hardening info (69). Tolerant parsing like earlier phases.
library;

import '../../../core/api/decode_helpers.dart';
import '../../../core/utils/parsing.dart';
import '../../phase4/domain/phase4.dart' show CanvasBoard;

String _s(Map<String, dynamic> j, List<String> keys, [String fallback = '']) =>
    (firstOf(j, keys) ?? fallback).toString();

bool _b(Map<String, dynamic> j, List<String> keys, [bool fallback = false]) =>
    boolOr(firstOf(j, keys), fallback: fallback);

enum ExportFormat {
  json('json', 'application/json'),
  csv('csv', 'text/csv');

  const ExportFormat(this.wire, this.mimeType);
  final String wire;
  final String mimeType;
}

class DataExport {
  const DataExport({
    required this.bytes,
    required this.format,
    required this.fileName,
    this.clientAssembled = false,
  });

  final List<int> bytes;
  final ExportFormat format;
  final String fileName;

  /// True when the server export endpoint was absent and the file was
  /// assembled in-app from the module collections (still authenticated).
  final bool clientAssembled;

  int get size => bytes.length;
}

class BoardShareLink {
  const BoardShareLink({
    required this.id,
    required this.boardId,
    this.token = '',
    this.url = '',
    this.createdAt,
    this.expiresAt,
    this.revoked = false,
  });

  final String id;
  final String boardId;
  final String token;

  /// Absolute or app-relative read-only link.
  final String url;
  final DateTime? createdAt;
  final DateTime? expiresAt;
  final bool revoked;

  bool get isActive => !revoked;

  /// Link to copy: server URL when given, else the app route for the token.
  String get copyableUrl =>
      url.isNotEmpty ? url : (token.isEmpty ? '' : '/shared/board/$token');

  factory BoardShareLink.fromJson(Map<String, dynamic> j,
      {String boardId = ''}) {
    final token = _s(j, ['token', 'share_token']);
    var url = _s(j, ['url', 'share_url', 'link', 'public_url']);
    if (url.isEmpty && token.isNotEmpty) url = '/shared/board/$token';
    return BoardShareLink(
      id: _s(j, ['id', 'share_id'], token),
      boardId: _s(j, ['board_id', 'board'], boardId),
      token: token,
      url: url,
      createdAt: parseApiDateTime(firstOf(j, ['created_at'])),
      expiresAt: parseApiDateTime(firstOf(j, ['expires_at', 'expiry'])),
      revoked: _b(j, ['revoked', 'is_revoked']) ||
          _s(j, ['status']) == 'revoked' ||
          j['revoked_at'] != null,
    );
  }

  static List<BoardShareLink> listFromData(dynamic data,
      {String boardId = ''}) {
    final map = mapFromData(data);
    final rows = (map['shares'] ?? map['links'] ?? map['items']) is List
        ? ((map['shares'] ?? map['links'] ?? map['items']) as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : mapListFromData(data);
    return rows
        .map((r) => BoardShareLink.fromJson(r, boardId: boardId))
        .where((s) => s.id.isNotEmpty || s.token.isNotEmpty)
        .toList(growable: false);
  }
}

/// A board as seen through a share link: always read-only.
class SharedBoard {
  const SharedBoard({required this.board, this.sharedBy = ''});

  final CanvasBoard board;
  final String sharedBy;

  factory SharedBoard.fromData(dynamic data) {
    final map = mapFromData(data);
    final inner = map['board'];
    final boardJson = inner is Map ? Map<String, dynamic>.from(inner) : map;
    return SharedBoard(
      board: CanvasBoard.fromJson(boardJson),
      sharedBy: _s(map, ['shared_by', 'owner_name', 'owner']),
    );
  }
}

class BackupStatus {
  const BackupStatus({
    this.reported = false,
    this.status = '',
    this.lastBackupAt,
    this.location = '',
    this.encrypted,
  });

  /// False when the server does not report backup status yet; the UI
  /// must say so honestly instead of implying backups exist.
  final bool reported;
  final String status;
  final DateTime? lastBackupAt;
  final String location;
  final bool? encrypted;

  factory BackupStatus.fromData(dynamic data) {
    final map = mapFromData(data);
    final inner = map['backup'];
    final j = inner is Map ? Map<String, dynamic>.from(inner) : map;
    if (j.isEmpty) return const BackupStatus();
    return BackupStatus(
      reported: true,
      status: _s(j, ['status', 'state']),
      lastBackupAt: parseApiDateTime(
          firstOf(j, ['last_backup_at', 'last_run_at', 'last_backup'])),
      location: _s(j, ['location', 'storage', 'destination']),
      encrypted: () {
        final v = firstOf(j, ['encrypted', 'encryption_enabled']);
        return v is bool ? v : null;
      }(),
    );
  }
}

class SecurityStatus {
  const SecurityStatus({
    this.reported = false,
    this.activeSessions,
    this.refreshCookieHttpOnly,
    this.twoFactorEnabled,
    this.passwordPolicy = '',
  });

  final bool reported;
  final int? activeSessions;
  final bool? refreshCookieHttpOnly;
  final bool? twoFactorEnabled;
  final String passwordPolicy;

  factory SecurityStatus.fromData(dynamic data) {
    final map = mapFromData(data);
    final inner = map['security'];
    final j = inner is Map ? Map<String, dynamic>.from(inner) : map;
    if (j.isEmpty) return const SecurityStatus();
    bool? asBool(List<String> keys) {
      final v = firstOf(j, keys);
      return v is bool ? v : null;
    }

    return SecurityStatus(
      reported: true,
      activeSessions: intOrNull(
          firstOf(j, ['active_sessions', 'session_count', 'sessions'])),
      refreshCookieHttpOnly: asBool([
        'refresh_cookie_httponly',
        'httponly_refresh_cookie',
        'refresh_cookie_http_only',
      ]),
      twoFactorEnabled:
          asBool(['two_factor_enabled', 'totp_enabled', 'mfa_enabled']),
      passwordPolicy: _s(j, ['password_policy']),
    );
  }
}
