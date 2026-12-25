import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_os/app/localization/generated/app_localizations.dart';
import 'package:personal_os/app/widgets/global_actions.dart';
import 'package:personal_os/features/notifications/data/notifications_repository.dart';
import 'package:personal_os/features/notifications/domain/app_notification.dart';
import 'package:personal_os/features/search/data/search_repository.dart';
import 'package:personal_os/features/search/domain/search_result.dart';

import '../../helpers/livefix_fakes.dart';

Widget _launcher({
  required String label,
  required Future<void> Function(BuildContext, WidgetRef) open,
  required List<dynamic> overrides,
}) =>
    livefixApp(
      Consumer(
        builder: (context, ref, _) => Center(
          child: ElevatedButton(
            onPressed: () => open(context, ref),
            child: Text(label),
          ),
        ),
      ),
      overrides: overrides,
    );

void main() {
  group('Search/notification parsing', () {
    test('grouped contract shape and routes', () {
      final results = SearchResults.fromData({
        'groups': [
          {
            'type': 'note',
            'total': 1,
            'items': [
              {
                'id': 'n1',
                'title': 'Alpha',
                'subtitle': 's',
                'url': '/notes/n1'
              },
            ],
          },
          {
            'type': 'task',
            'total': 1,
            'items': [
              {'id': 't1', 'title': 'Do it'},
            ],
          },
        ],
      });
      expect(results.total, 2);
      expect(results.groups.first.items.single.route, '/notes/n1');
      expect(results.groups.last.items.single.route, '/planner/tasks');
    });

    test('unread count shapes', () {
      expect(AppNotification.unreadCountFromJson({'unread_count': 3}), 3);
      expect(AppNotification.unreadCountFromJson({'count': 2}), 2);
      expect(AppNotification.unreadCountFromJson(5), 5);
    });
  });

  testWidgets('Search palette grouped results, empty and error',
      (tester) async {
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    final search = FakeSearchRepository(
      results: const SearchResults(groups: [
        SearchGroup(type: 'note', total: 1, items: [
          SearchItem(
              id: 'n1', type: 'note', title: 'Alpha note', subtitle: 'body'),
        ]),
        SearchGroup(type: 'task', total: 1, items: [
          SearchItem(id: 't1', type: 'task', title: 'Alpha task'),
        ]),
      ]),
    );
    await tester.pumpWidget(_launcher(
      label: 'open-search',
      open: showGlobalSearch,
      overrides: [searchRepositoryProvider.overrideWithValue(search)],
    ));
    await tester.tap(find.text('open-search'));
    await tester.pumpAndSettle();
    expect(find.text(l10n.paletteActions.toUpperCase()), findsOneWidget);
    expect(find.text(l10n.paletteCreateTask), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'alpha');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(search.lastQuery, 'alpha');
    expect(search.lastTypes, [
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
      'area'
    ]);
    expect(find.text('Alpha note'), findsOneWidget);
    expect(find.text('Alpha task'), findsOneWidget);
    expect(find.textContaining('Notes (1)'), findsOneWidget);

    // No-results state.
    search.results = const SearchResults();
    await tester.enterText(find.byType(TextField).last, 'zzzz');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text(l10n.searchNoResultsTitle), findsOneWidget);

    // Error state with retry.
    search.fail = true;
    await tester.enterText(find.byType(TextField).last, 'boom');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text(l10n.errorTimeout), findsOneWidget);
    expect(find.text(l10n.retry), findsOneWidget);
  });

  testWidgets('Bell shows unread count; list mark-all-read', (tester) async {
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    final repo = FakeNotificationsRepository(items: [
      AppNotification(
          id: '1',
          title: 'First',
          body: 'b1',
          createdAt: DateTime(2026, 12, 20)),
      const AppNotification(id: '2', title: 'Second', isRead: true),
    ]);
    await tester.pumpWidget(livefixApp(
      const Align(
          alignment: Alignment.topRight, child: NotificationsBellButton()),
      overrides: [notificationsRepositoryProvider.overrideWithValue(repo)],
    ));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.byTooltip(l10n.notifications));
    await tester.pumpAndSettle();
    expect(find.text('First'), findsOneWidget);
    expect(find.text('Second'), findsOneWidget);

    await tester.tap(find.text(l10n.notificationsMarkAllRead));
    await tester.pumpAndSettle();
    expect(repo.items.every((n) => n.isRead), isTrue);
  });

  testWidgets('Notifications empty and error states', (tester) async {
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.pumpWidget(_launcher(
      label: 'open-notifications',
      open: (ctx, _) => showNotifications(ctx),
      overrides: [
        notificationsRepositoryProvider
            .overrideWithValue(FakeNotificationsRepository()),
      ],
    ));
    await tester.tap(find.text('open-notifications'));
    await tester.pumpAndSettle();
    expect(find.text(l10n.notificationsEmptyTitle), findsOneWidget);
    await tester.tap(find.text(l10n.close));
    await tester.pumpAndSettle();

    final failing = FakeNotificationsRepository()..fail = true;
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(_launcher(
      label: 'open-notifications',
      open: (ctx, _) => showNotifications(ctx),
      overrides: [notificationsRepositoryProvider.overrideWithValue(failing)],
    ));
    await tester.tap(find.text('open-notifications'));
    await tester.pumpAndSettle();
    expect(find.text(l10n.errorTimeout), findsOneWidget);
    expect(find.text(l10n.retry), findsOneWidget);
  });
}
