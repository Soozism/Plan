import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_os/core/api/api_result.dart';
import 'package:personal_os/features/phase4/domain/phase4.dart';
import 'package:personal_os/features/phase6/data/phase6_repository.dart';
import 'package:personal_os/features/phase6/domain/phase6.dart';
import 'package:personal_os/features/phase6/presentation/phase6_pages.dart';

import '../../helpers/livefix_fakes.dart';

void _desktop(WidgetTester tester) {
  tester.view.physicalSize = const Size(1600, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

class _FakePhase6Repository extends Phase6Repository {
  _FakePhase6Repository() : super(null);

  List<BoardShareLink> shares = const [
    BoardShareLink(
      id: 's1',
      boardId: 'b1',
      token: 'tok123',
      url: '/shared/board/tok123',
    ),
  ];
  final List<String> revoked = [];
  final List<ExportFormat> exports = [];

  @override
  Future<ApiResult<DataExport>> exportData(ExportFormat format) async {
    exports.add(format);
    return ApiSuccess(DataExport(
      bytes: utf8.encode('{"tasks":[]}'),
      format: format,
      fileName: 'personal-os-export.${format.wire}',
    ));
  }

  @override
  Future<ApiResult<List<BoardShareLink>>> boardShares(String boardId) async =>
      ApiSuccess(shares);

  @override
  Future<ApiResult<BoardShareLink>> createBoardShare(String boardId) async {
    const link = BoardShareLink(
      id: 's2',
      boardId: 'b1',
      token: 'tok999',
      url: '/shared/board/tok999',
    );
    shares = [link];
    return const ApiSuccess(link);
  }

  @override
  Future<ApiResult<void>> revokeBoardShare(
      String boardId, BoardShareLink share) async {
    revoked.add(share.id);
    shares = const [];
    return const ApiSuccess(null);
  }

  @override
  Future<ApiResult<SharedBoard>> sharedBoard(String token) async =>
      const ApiSuccess(SharedBoard(
        board: CanvasBoard(
          id: 'b1',
          title: 'Germany migration strategy map',
          cards: [
            BoardCard(
              id: 'c1',
              entityType: 'task',
              entityId: 't1',
              title: 'anabin degree check',
              status: 'todo',
            ),
            BoardCard(
              id: 'c2',
              entityType: 'task',
              entityId: 't2',
              title: 'Resume rewrite',
              status: 'in_progress',
            ),
          ],
          edges: [
            BoardEdge(
                id: 'e1', fromCardId: 'c1', toCardId: 'c2', label: 'blocks'),
          ],
        ),
      ));

  @override
  Future<ApiResult<BackupStatus>> backupStatus() async =>
      const ApiSuccess(BackupStatus());

  @override
  Future<ApiResult<SecurityStatus>> securityStatus() async =>
      const ApiSuccess(SecurityStatus(
        reported: true,
        activeSessions: 2,
        refreshCookieHttpOnly: true,
      ));
}

void main() {
  testWidgets('export downloads authenticated bytes via the saver',
      (tester) async {
    _desktop(tester);
    final repo = _FakePhase6Repository();
    final saved = <(String, int, String)>[];
    await tester.pumpWidget(livefixApp(
      const ExportPage(),
      overrides: [
        phase6RepositoryProvider.overrideWithValue(repo),
        exportSaverProvider.overrideWithValue(
          (fileName, bytes, mime) async =>
              saved.add((fileName, bytes.length, mime)),
        ),
      ],
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Download JSON'));
    await tester.pumpAndSettle();
    expect(repo.exports, [ExportFormat.json]);
    expect(saved.single.$1, endsWith('.json'));
    expect(saved.single.$3, 'application/json');
    expect(find.textContaining('Export saved'), findsOneWidget);
    // Honest backup pending, not a fake green check.
    expect(find.textContaining('not reported by the server'), findsOneWidget);
  });

  testWidgets('share panel: copy link, then revoke removes it', (tester) async {
    _desktop(tester);
    final repo = _FakePhase6Repository();
    String? clipboard;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.pumpWidget(livefixApp(
      const ShareBoardPanel(boardId: 'b1'),
      overrides: [phase6RepositoryProvider.overrideWithValue(repo)],
    ));
    await tester.pumpAndSettle();
    expect(find.text('/shared/board/tok123'), findsOneWidget);

    await tester.tap(find.text('Copy link'));
    await tester.pumpAndSettle();
    expect(clipboard, '/shared/board/tok123');
    expect(find.textContaining('Share link copied'), findsWidgets);

    await tester.tap(find.text('Revoke'));
    await tester.pumpAndSettle();
    expect(repo.revoked, ['s1']);
    expect(find.text('/shared/board/tok123'), findsNothing);
    expect(find.textContaining('No active share link'), findsOneWidget);
  });

  testWidgets('shared board view is read-only with cards and edges',
      (tester) async {
    _desktop(tester);
    final repo = _FakePhase6Repository();
    await tester.pumpWidget(livefixApp(
      const SharedBoardPage(token: 'tok123'),
      overrides: [phase6RepositoryProvider.overrideWithValue(repo)],
    ));
    await tester.pumpAndSettle();

    expect(find.text('Read-only'), findsOneWidget);
    expect(find.text('Germany migration strategy map'), findsOneWidget);
    expect(find.text('anabin degree check'), findsWidgets);
    expect(find.textContaining('blocks'), findsWidgets);
    // No editing affordances on the public view.
    expect(find.byIcon(Icons.add_rounded), findsNothing);
    expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
  });
}
