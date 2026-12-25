import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_os/core/api/api_result.dart';
import 'package:personal_os/features/ai_assistant/data/ai_repository.dart';
import 'package:personal_os/features/ai_assistant/domain/ai_conversation.dart';
import 'package:personal_os/features/phase5/data/phase5_repository.dart';
import 'package:personal_os/features/phase5/domain/phase5.dart';
import 'package:personal_os/features/phase5/presentation/phase5_pages.dart';
import 'package:personal_os/features/relations/domain/relations.dart';

import '../../helpers/livefix_fakes.dart';

void _desktop(WidgetTester tester) {
  tester.view.physicalSize = const Size(1600, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

class _FakePhase5Repository extends Phase5Repository {
  _FakePhase5Repository() : super(null);

  final List<List<String>> accepted = [];

  @override
  Future<ApiResult<DayPlanProposal>> generateDayPlan(DateTime date) async {
    final day = DateTime(date.year, date.month, date.day);
    return ApiSuccess(DayPlanProposal(
      date: day,
      capacityMinutes: 300,
      mode: 'local_rule_based',
      blocks: [
        DayPlanBlock(
          id: 'b1',
          taskId: 't1',
          title: 'German lesson',
          start: day.add(const Duration(hours: 18)),
          end: day.add(const Duration(hours: 19)),
          reason: 'Due today, fits after work',
          citations: const [
            EntityRef(type: 'goal', id: 'g1', title: 'Germany goal'),
          ],
        ),
        DayPlanBlock(
          id: 'b2',
          taskId: 't2',
          title: 'Open source PR',
          start: day.add(const Duration(hours: 19, minutes: 10)),
          end: day.add(const Duration(hours: 20, minutes: 10)),
        ),
      ],
    ));
  }

  @override
  Future<ApiResult<DayPlanAcceptResult>> acceptDayPlan(
      DateTime date, List<DayPlanBlock> kept) async {
    accepted.add([for (final b in kept) b.title]);
    return ApiSuccess(DayPlanAcceptResult(createdCount: kept.length));
  }

  @override
  Future<ApiResult<WeeklyNarrative>> weeklyNarrative(DateTime date) async =>
      const ApiSuccess(WeeklyNarrative(
        mode: 'local_rule_based',
        tasksDone: 4,
        spentRial: '2500000',
        sections: [
          NarrativeSection(
            title: 'Projects',
            body: 'Migration project moved forward this week.',
            citations: [
              EntityRef(type: 'project', id: 'p1', title: 'Migration'),
              EntityRef(type: 'contact', id: 'c1', title: 'Referrer'),
            ],
          ),
        ],
      ));
}

void main() {
  testWidgets('day plan: generate, drop a block, accept creates kept blocks',
      (tester) async {
    _desktop(tester);
    final repo = _FakePhase5Repository();
    await tester.pumpWidget(livefixApp(
      const DayPlanPage(),
      overrides: [phase5RepositoryProvider.overrideWithValue(repo)],
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Generate proposal').first);
    await tester.pumpAndSettle();
    expect(find.text('German lesson'), findsOneWidget);
    expect(find.text('Open source PR'), findsOneWidget);
    expect(find.textContaining('Local rule-based'), findsOneWidget);
    expect(find.text('Germany goal'), findsOneWidget); // citation chip

    // Drop the second block, then accept.
    await tester.tap(find.text('Drop').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accept selected blocks'));
    await tester.pumpAndSettle();

    expect(repo.accepted, [
      ['German lesson']
    ]);
    expect(find.textContaining('1 blocks created'), findsOneWidget);
  });

  testWidgets('weekly narrative renders sections with entity chips',
      (tester) async {
    _desktop(tester);
    final repo = _FakePhase5Repository();
    await tester.pumpWidget(livefixApp(
      const WeeklyNarrativePage(),
      overrides: [phase5RepositoryProvider.overrideWithValue(repo)],
    ));
    await tester.pumpAndSettle();

    expect(
        find.textContaining('Migration project moved forward'), findsOneWidget);
    expect(find.text('Migration'), findsOneWidget);
    expect(find.text('Referrer'), findsOneWidget);
    expect(find.textContaining('2,500,000'), findsOneWidget); // rials
    // Chips are tappable (navigation is a no-op without a router).
    await tester.tap(find.text('Migration'));
    await tester.pumpAndSettle();
  });

  testWidgets('approvals: approve executes and shows the result',
      (tester) async {
    _desktop(tester);
    final ai = FakeAiRepository(
      conversations: const [],
      messages: const {},
      approvals: const [
        AiApproval(
          id: 'a1',
          actionType: 'create_task',
          title: 'Create task: Send resume',
          detail: 'From chat',
          status: 'pending',
        ),
      ],
    );
    await tester.pumpWidget(livefixApp(
      const ApprovalsPage(),
      overrides: [aiRepositoryProvider.overrideWithValue(ai)],
    ));
    await tester.pumpAndSettle();
    expect(find.text('Create task: Send resume'), findsOneWidget);

    await tester.tap(find.text('Approve'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Result: Action executed'), findsOneWidget);
    expect(find.text('Executed'), findsWidgets);
  });
}
