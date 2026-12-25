import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_os/app/localization/generated/app_localizations.dart';
import 'package:personal_os/core/design_system/components/async_region.dart';
import 'package:personal_os/features/ai_assistant/data/ai_repository.dart';
import 'package:personal_os/features/ai_assistant/domain/ai_conversation.dart';
import 'package:personal_os/features/ai_assistant/presentation/ai_assistant_page.dart';
import 'package:personal_os/features/voice/data/voice_repository.dart';
import 'package:personal_os/features/voice/domain/voice.dart';
import 'package:personal_os/features/voice/presentation/voice_page.dart';

import '../../helpers/livefix_fakes.dart';

void main() {
  group('AI/voice parsing', () {
    test('message envelope and approval parse (actual backend shape)', () {
      final m = AiMessage.fromJson({
        'user_message': {
          'id': 'm0',
          'conversation_id': 'c1',
          'role': 'user',
          'content': 'hello',
          'provider': '',
          'model': '',
          'data': {},
          'created_at': '2026-12-23T10:00:00Z',
          'updated_at': '2026-12-23T10:00:00Z',
        },
        'assistant_message': {
          'id': 'm1',
          'conversation_id': 'c1',
          'role': 'assistant',
          'content': 'hi',
          'provider': 'local',
          'model': 'echo',
          'data': {},
          'created_at': '2026-12-23T10:00:01Z',
          'updated_at': '2026-12-23T10:00:01Z',
        },
      });
      expect(m.id, 'm1');
      expect(m.content, 'hi');
      expect(m.conversationId, 'c1');
      final approval = AiApproval.fromJson({
        'id': 'ap1',
        'conversation_id': 'c1',
        'action_type': 'create_task',
        'title': 'Create task',
        'description': 'details',
        'payload': {},
        'status': 'pending',
      });
      expect(approval.isPending, isTrue);
      expect(approval.conversationId, 'c1');
      expect(approval.detail, 'details');
    });

    test('transcription and interpret shapes parse', () {
      final t = Transcription.fromJson(
          {'id': 't1', 'status': 'processing', 'text': ''});
      expect(t.isTerminal, isFalse);
      final c = InterpretedCommand.fromJson({
        'intent': 'create_task',
        'confidence': 0.75,
        'entities': {'title': 'X'},
      });
      expect(c.intent, 'create_task');
      expect(c.entities['title'], 'X');
    });
  });

  testWidgets('AI loading, empty and error states', (tester) async {
    setPhoneSize(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    final hanging = FakeAiRepository()..hang = true;
    await tester.pumpWidget(livefixApp(
      const AiAssistantPage(),
      overrides: [aiRepositoryProvider.overrideWithValue(hanging)],
    ));
    await tester.pump();
    expect(find.byType(SkeletonRows), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(livefixApp(
      const AiAssistantPage(),
      overrides: [aiRepositoryProvider.overrideWithValue(FakeAiRepository())],
    ));
    await tester.pumpAndSettle();
    expect(find.text(l10n.aiEmptyTitle), findsOneWidget);

    final failing = FakeAiRepository()..fail = true;
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(livefixApp(
      const AiAssistantPage(),
      overrides: [aiRepositoryProvider.overrideWithValue(failing)],
    ));
    await tester.pumpAndSettle();
    expect(find.text(l10n.errorTimeout), findsOneWidget);
    expect(find.text(l10n.retry), findsOneWidget);
  });

  testWidgets('AI conversation send and display', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    final ai = FakeAiRepository(
      conversations: const [AiConversation(id: 'c1', title: 'Planning')],
      approvals: const [
        AiApproval(
          id: 'ap1',
          conversationId: 'c1',
          actionType: 'create_task',
          title: 'Create task X',
          status: 'pending',
        ),
      ],
      messages: {
        'c1': const [
          AiMessage(id: 'm1', role: 'user', content: 'Hello'),
          AiMessage(id: 'm2', role: 'assistant', content: 'Hi there'),
        ],
      },
    );
    await tester.pumpWidget(livefixApp(
      const AiAssistantPage(),
      overrides: [aiRepositoryProvider.overrideWithValue(ai)],
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Planning'));
    await tester.pumpAndSettle();
    expect(find.text('Hello'), findsOneWidget);
    expect(find.text('Hi there'), findsOneWidget);
    expect(find.textContaining('Create task X'), findsOneWidget);
    await tester.tap(find.text(l10n.aiApprove));
    await tester.pumpAndSettle();
    expect(ai.approvals, isEmpty);
    expect(find.textContaining('Create task X'), findsNothing);

    await tester.enterText(find.byType(TextFormField).last, 'Plan my day');
    await tester.tap(find.text(l10n.aiSend));
    await tester.pumpAndSettle();
    expect(find.text('Plan my day'), findsOneWidget);
    expect(find.text('Reply to: Plan my day'), findsOneWidget);
  });

  testWidgets('Voice empty transcription and interpret flow', (tester) async {
    setPhoneSize(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.pumpWidget(livefixApp(
      const VoicePage(),
      overrides: [
        voiceRepositoryProvider.overrideWithValue(FakeVoiceRepository())
      ],
    ));
    await tester.pumpAndSettle();
    expect(find.text(l10n.voiceNoTranscription), findsOneWidget);
    expect(find.text(l10n.voiceUploadAudio), findsOneWidget);

    await tester.enterText(
        find.byType(TextFormField).last, 'Call Sara tomorrow');
    await tester.tap(find.text(l10n.voiceInterpret));
    await tester.pumpAndSettle();
    expect(find.textContaining('create_task'), findsOneWidget);
    expect(find.textContaining('90%'), findsOneWidget);
    expect(find.textContaining('Call Sara'), findsWidgets);
  });

  testWidgets('Voice interpret error is shown honestly', (tester) async {
    setPhoneSize(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    final voice = FakeVoiceRepository()..fail = true;
    await tester.pumpWidget(livefixApp(
      const VoicePage(),
      overrides: [voiceRepositoryProvider.overrideWithValue(voice)],
    ));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'anything');
    await tester.tap(find.text(l10n.voiceInterpret));
    await tester.pumpAndSettle();
    expect(find.text(l10n.errorTimeout), findsOneWidget);
  });
}
