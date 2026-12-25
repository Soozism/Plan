import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_os/app/localization/generated/app_localizations.dart';
import 'package:personal_os/core/design_system/components/async_region.dart';
import 'package:personal_os/features/attachments/data/attachments_repository.dart';
import 'package:personal_os/features/attachments/domain/attachment.dart';
import 'package:personal_os/features/attachments/presentation/attachments_section.dart';
import 'package:personal_os/features/notes/data/notes_repository.dart';
import 'package:personal_os/features/notes/domain/note.dart';
import 'package:personal_os/features/notes/presentation/notes_page.dart';
import 'package:personal_os/features/relations/data/relations_repository.dart';

import '../../helpers/livefix_fakes.dart';

Note _note(String id, String title, {bool pinned = false}) => Note(
      id: id,
      title: title,
      body: 'Body of $title',
      isPinned: pinned,
      updatedAt: DateTime(2026, 12, 20),
    );

Widget _app(FakeNotesRepository notes, FakeAttachmentsRepository attachments) =>
    livefixApp(
      const NotesPage(),
      overrides: [
        notesRepositoryProvider.overrideWithValue(notes),
        attachmentsRepositoryProvider.overrideWithValue(attachments),
        relationsRepositoryProvider
            .overrideWithValue(FakeRelationsRepository()),
      ],
    );

void main() {
  group('Note parsing', () {
    test('accepts contract shape and aliases', () {
      final note = Note.fromJson({
        'id': 7,
        'title': 'T',
        'content': 'C',
        'pinned': true,
        'archived': false,
        'folder': 'f1',
        'tags': [
          {'id': 'tag1'},
          'tag2',
        ],
        'updated_at': '2026-12-20T10:00:00Z',
      });
      expect(note.id, '7');
      expect(note.body, 'C');
      expect(note.isPinned, isTrue);
      expect(note.folderId, 'f1');
      expect(note.tagIds, ['tag1', 'tag2']);
    });

    test('draft sends backend content field, no read-only is_archived', () {
      final json =
          const NoteDraft(title: 'T', body: 'B', isArchived: true).toJson();
      expect(json['content'], 'B');
      expect(json.containsKey('body'), isFalse);
      expect(json.containsKey('is_archived'), isFalse);
    });
  });

  testWidgets('Notes loading state shows skeletons', (tester) async {
    setPhoneSize(tester);
    final notes = FakeNotesRepository()..hang = true;
    await tester.pumpWidget(_app(notes, FakeAttachmentsRepository()));
    await tester.pump();
    expect(find.byType(SkeletonRows), findsWidgets);
    expect(find.text('Waiting on backend'), findsNothing);
  });

  testWidgets('Notes empty state offers create', (tester) async {
    setPhoneSize(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    await tester
        .pumpWidget(_app(FakeNotesRepository(), FakeAttachmentsRepository()));
    await tester.pumpAndSettle();
    expect(find.text(l10n.notesEmptyTitle), findsOneWidget);
    expect(find.text(l10n.notesNew), findsWidgets);
  });

  testWidgets('Notes error state shows retry', (tester) async {
    setPhoneSize(tester);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    final notes = FakeNotesRepository(notes: [_note('1', 'Alpha')])
      ..fail = true;
    await tester.pumpWidget(_app(notes, FakeAttachmentsRepository()));
    await tester.pumpAndSettle();
    expect(find.text(l10n.errorTimeout), findsWidgets);
    expect(find.text(l10n.retry), findsWidgets);
  });

  testWidgets('Notes list, editor autosave, pin and attachments',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    final notes = FakeNotesRepository(
      notes: [_note('1', 'Alpha'), _note('2', 'Beta', pinned: true)],
      folders: const [NoteFolder(id: 'f1', name: 'Work', noteCount: 2)],
    )..versions = const [
        NoteVersion(id: 'v1', version: 1, title: 'Alpha', body: 'old')
      ];
    final attachments = FakeAttachmentsRepository(items: const [
      Attachment(
          id: 'a1',
          entityType: 'note',
          entityId: '1',
          fileName: 'spec.pdf',
          sizeBytes: 12),
    ]);
    await tester.pumpWidget(_app(notes, attachments));
    await tester.pumpAndSettle();

    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('Beta'), findsOneWidget);
    expect(find.textContaining('Work'), findsWidgets);

    await tester.tap(find.text('Alpha'));
    await tester.pumpAndSettle();
    expect(find.text(l10n.attachmentsTitle), findsOneWidget);
    expect(find.text('spec.pdf'), findsOneWidget);

    // Autosave after debounce.
    final bodyField = find.widgetWithText(TextFormField, 'Body of Alpha');
    expect(bodyField, findsOneWidget);
    await tester.enterText(bodyField, 'Updated body');
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
    expect(find.text(l10n.notesSaved), findsOneWidget);
    expect(notes.notes.firstWhere((n) => n.id == '1').body, 'Updated body');

    // Pin toggles through the repository.
    await tester.tap(find.byTooltip(l10n.notesPin));
    await tester.pumpAndSettle();
    expect(notes.notes.firstWhere((n) => n.id == '1').isPinned, isTrue);
  });

  testWidgets('Attachments section empty and error states', (tester) async {
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    final empty = FakeAttachmentsRepository();
    await tester.pumpWidget(livefixApp(
      const AttachmentsSection(entityType: 'note', entityId: '1'),
      overrides: [attachmentsRepositoryProvider.overrideWithValue(empty)],
    ));
    await tester.pumpAndSettle();
    expect(find.text(l10n.attachmentsEmpty), findsOneWidget);

    final failing = FakeAttachmentsRepository()..fail = true;
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(livefixApp(
      const AttachmentsSection(entityType: 'note', entityId: '1'),
      overrides: [attachmentsRepositoryProvider.overrideWithValue(failing)],
    ));
    await tester.pumpAndSettle();
    expect(find.text(l10n.errorTimeout), findsOneWidget);
    expect(find.text(l10n.retry), findsOneWidget);
  });
}
