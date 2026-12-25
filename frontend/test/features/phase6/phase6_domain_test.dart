import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/app/router/app_router.dart';
import 'package:personal_os/features/auth/domain/app_user.dart';
import 'package:personal_os/features/auth/presentation/auth_controller.dart';
import 'package:personal_os/features/phase6/domain/phase6.dart';

void main() {
  group('board share link', () {
    test('token-only payload builds the app route', () {
      final link =
          BoardShareLink.fromJson({'id': 's1', 'token': 'abc'}, boardId: 'b1');
      expect(link.copyableUrl, '/shared/board/abc');
      expect(link.isActive, isTrue);
    });

    test('revoked links are inactive', () {
      final link = BoardShareLink.fromJson(
          {'id': 's1', 'token': 'abc', 'revoked_at': '2026-12-23T10:00:00'});
      expect(link.isActive, isFalse);
    });

    test('shared board parses nested board payload', () {
      final shared = SharedBoard.fromData({
        'shared_by': 'sooz',
        'board': {
          'id': 'b1',
          'title': 'Strategy',
          'cards': [
            {
              'id': 'c1',
              'entity_type': 'task',
              'entity_id': 't1',
              'title': 'anabin',
              'x': 0,
              'y': 0,
            }
          ],
          'edges': [],
        },
      });
      expect(shared.board.cards.single.title, 'anabin');
      expect(shared.sharedBy, 'sooz');
    });
  });

  group('hardening info', () {
    test('absent backup status is honestly unreported', () {
      expect(BackupStatus.fromData(const {}).reported, isFalse);
      final b = BackupStatus.fromData({
        'status': 'ok',
        'last_backup_at': '2026-12-23T01:00:00',
        'encrypted': true,
      });
      expect(b.reported, isTrue);
      expect(b.lastBackupAt, isNotNull);
    });

    test('security status parses session/cookie/2fa', () {
      final s = SecurityStatus.fromData({
        'active_sessions': 3,
        'refresh_cookie_httponly': true,
        'two_factor_enabled': false,
      });
      expect(s.activeSessions, 3);
      expect(s.refreshCookieHttpOnly, isTrue);
      expect(s.twoFactorEnabled, isFalse);
    });
  });

  group('shared route auth', () {
    test('shared board is reachable signed-out and signed-in', () {
      final uri = Uri.parse('/shared/board/tok123');
      expect(authRedirect(const AuthUnauthenticated(), uri), isNull);
      expect(
        authRedirect(
          const AuthAuthenticated(AppUser(id: 'u1', email: 'a@b.c')),
          uri,
        ),
        isNull,
      );
    });
  });
}
