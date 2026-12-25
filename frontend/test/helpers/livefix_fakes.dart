import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:dio/dio.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_os/app/localization/generated/app_localizations.dart';
import 'package:personal_os/core/api/api_client.dart';
import 'package:personal_os/core/api/api_result.dart';
import 'package:personal_os/core/design_system/theme.dart';
import 'package:personal_os/core/errors/app_error.dart';
import 'package:personal_os/core/storage/token_store.dart';
import 'package:personal_os/features/ai_assistant/data/ai_repository.dart';
import 'package:personal_os/features/ai_assistant/domain/ai_conversation.dart';
import 'package:personal_os/features/analytics/data/analytics_repository.dart';
import 'package:personal_os/features/analytics/domain/analytics.dart';
import 'package:personal_os/features/attachments/data/attachments_repository.dart';
import 'package:personal_os/features/attachments/domain/attachment.dart';
import 'package:personal_os/features/notes/data/notes_repository.dart';
import 'package:personal_os/features/notes/domain/note.dart';
import 'package:personal_os/features/notifications/data/notifications_repository.dart';
import 'package:personal_os/features/notifications/domain/app_notification.dart';
import 'package:personal_os/features/search/data/search_repository.dart';
import 'package:personal_os/features/search/domain/search_result.dart';
import 'package:personal_os/features/voice/data/voice_repository.dart';
import 'package:personal_os/features/relations/data/relations_repository.dart';
import 'package:personal_os/features/relations/domain/relations.dart';
import 'package:personal_os/features/voice/domain/voice.dart';

Widget livefixApp(Widget home, {List<dynamic> overrides = const []}) =>
    ProviderScope(
      overrides: overrides.cast(),
      child: MaterialApp(
        theme: AppTheme.build(brightness: Brightness.light, persian: false),
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(body: home),
      ),
    );

void setPhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

ApiClient _unusedApi() => testApiClient(Dio(), MemoryTokenStore());

Paged<T> paged<T>(List<T> items) => Paged<T>(
      items: items,
      total: items.length,
      page: 1,
      pageSize: 100,
      totalPages: 1,
      hasNext: false,
      hasPrevious: false,
    );

/// Shared failure/hang switches for the fakes below.
mixin FakeBehaviour {
  bool fail = false;
  bool hang = false;

  Future<ApiResult<T>> respond<T>(T data) {
    if (hang) return Completer<ApiResult<T>>().future;
    if (fail) return Future.value(ApiFailure<T>(const TimeoutError()));
    return Future.value(ApiSuccess<T>(data));
  }
}

class FakeNotesRepository extends NotesRepository with FakeBehaviour {
  FakeNotesRepository({List<Note>? notes, List<NoteFolder>? folders})
      : notes = notes ?? [],
        folders = folders ?? [],
        super(_unusedApi());

  List<Note> notes;
  List<NoteFolder> folders;
  List<NoteVersion> versions = const [];
  int _seq = 100;

  @override
  Future<ApiResult<Paged<Note>>> listNotes(NotesQuery query) {
    final filtered = notes.where((n) {
      if (query.archived != null && n.isArchived != query.archived) {
        return false;
      }
      if (query.pinned != null && n.isPinned != query.pinned) {
        return false;
      }
      if (query.folderId != null && n.folderId != query.folderId) {
        return false;
      }
      if (query.search.trim().isNotEmpty &&
          !'${n.title} ${n.body}'
              .toLowerCase()
              .contains(query.search.trim().toLowerCase())) {
        return false;
      }
      return true;
    }).toList();
    return respond(paged(filtered));
  }

  @override
  Future<ApiResult<Note>> getNote(String id) =>
      respond(notes.firstWhere((n) => n.id == id));

  @override
  Future<ApiResult<Note>> createNote(NoteDraft draft) {
    final note = Note(
      id: 'n${_seq++}',
      title: draft.title,
      body: draft.body,
      folderId: draft.folderId,
      updatedAt: DateTime(2026, 12, 23),
    );
    notes = [note, ...notes];
    return respond(note);
  }

  @override
  Future<ApiResult<Note>> updateNote(String id, Map<String, dynamic> patch) {
    final i = notes.indexWhere((n) => n.id == id);
    var note = notes[i];
    note = note.copyWith(
      title: patch['title'] as String?,
      body: (patch['content'] ?? patch['body']) as String?,
      folderId: patch['folder_id'] as String?,
      clearFolder: patch.containsKey('folder_id') && patch['folder_id'] == null,
      isPinned: patch['is_pinned'] as bool?,
      isArchived: patch['is_archived'] as bool?,
      updatedAt: DateTime(2026, 12, 23),
    );
    notes = [...notes]..[i] = note;
    return respond(note);
  }

  @override
  Future<ApiResult<Note>> runNoteAction(String id, String action) {
    final i = notes.indexWhere((n) => n.id == id);
    var note = notes[i];
    note = note.copyWith(
      isPinned: action == 'pin'
          ? true
          : action == 'unpin'
              ? false
              : null,
      isArchived: action == 'archive'
          ? true
          : action == 'unarchive'
              ? false
              : null,
    );
    notes = [...notes]..[i] = note;
    return respond(note);
  }

  @override
  Future<ApiResult<void>> deleteNote(String id) {
    notes = notes.where((n) => n.id != id).toList();
    return respond(null);
  }

  @override
  Future<ApiResult<List<NoteVersion>>> noteVersions(String id) =>
      respond(versions);

  @override
  Future<ApiResult<List<NoteFolder>>> listFolders() => respond(folders);

  @override
  Future<ApiResult<NoteFolder>> createFolder(String name) {
    final folder = NoteFolder(id: 'f${_seq++}', name: name);
    folders = [...folders, folder];
    return respond(folder);
  }
}

class FakeAttachmentsRepository extends AttachmentsRepository
    with FakeBehaviour {
  FakeAttachmentsRepository({List<Attachment>? items})
      : items = items ?? [],
        super(_unusedApi());

  List<Attachment> items;

  @override
  Future<ApiResult<List<Attachment>>> listFor({
    required String entityType,
    required String entityId,
  }) =>
      respond(items.where((a) => a.entityId == entityId).toList());

  @override
  Future<ApiResult<Attachment>> upload({
    required String entityType,
    required String entityId,
    required List<int> bytes,
    required String fileName,
  }) {
    final a = Attachment(
      id: 'a${items.length + 1}',
      entityType: entityType,
      entityId: entityId,
      fileName: fileName,
      sizeBytes: bytes.length,
    );
    items = [...items, a];
    return respond(a);
  }

  @override
  Future<ApiResult<List<int>>> download(String id) => respond([1, 2, 3]);

  @override
  Future<ApiResult<void>> delete(String id) {
    items = items.where((a) => a.id != id).toList();
    return respond(null);
  }
}

class FakeNotificationsRepository extends NotificationsRepository
    with FakeBehaviour {
  FakeNotificationsRepository({List<AppNotification>? items})
      : items = items ?? [],
        super(_unusedApi());

  List<AppNotification> items;

  @override
  Future<ApiResult<Paged<AppNotification>>> list({bool? unread}) => respond(
        paged(unread == true ? items.where((n) => !n.isRead).toList() : items),
      );

  @override
  Future<ApiResult<int>> unreadCount() =>
      respond(items.where((n) => !n.isRead).length);

  @override
  Future<ApiResult<void>> markRead(String id) {
    items = [for (final n in items) n.id == id ? n.copyWith(isRead: true) : n];
    return respond(null);
  }

  @override
  Future<ApiResult<void>> markAllRead() {
    items = [for (final n in items) n.copyWith(isRead: true)];
    return respond(null);
  }
}

class FakeSearchRepository extends SearchRepository with FakeBehaviour {
  FakeSearchRepository({this.results = const SearchResults()})
      : super(_unusedApi());

  SearchResults results;
  String? lastQuery;
  List<String>? lastTypes;

  @override
  Future<ApiResult<SearchResults>> search(
    String query, {
    List<String> types = const [
      'task',
      'project',
      'contact',
      'note',
      'goal',
      'habit'
    ],
    int page = 1,
    int pageSize = 20,
  }) {
    lastQuery = query;
    lastTypes = types;
    return respond(results);
  }
}

class FakeAiRepository extends AiRepository with FakeBehaviour {
  FakeAiRepository({
    List<AiConversation>? conversations,
    Map<String, List<AiMessage>>? messages,
    List<AiApproval>? approvals,
  })  : conversations = conversations ?? [],
        messagesById = messages ?? {},
        approvals = approvals ?? [],
        super(_unusedApi());

  List<AiConversation> conversations;
  Map<String, List<AiMessage>> messagesById;
  List<AiApproval> approvals;
  int _seq = 100;

  @override
  Future<ApiResult<Paged<AiConversation>>> listConversations() =>
      respond(paged(conversations));

  @override
  Future<ApiResult<AiConversation>> createConversation({String title = ''}) {
    final c = AiConversation(id: 'c${_seq++}', title: title);
    conversations = [c, ...conversations];
    messagesById[c.id] = [];
    return respond(c);
  }

  @override
  Future<ApiResult<void>> deleteConversation(String id) {
    conversations = conversations.where((c) => c.id != id).toList();
    return respond(null);
  }

  @override
  Future<ApiResult<List<AiMessage>>> messages(String conversationId) =>
      respond(messagesById[conversationId] ?? const []);

  @override
  Future<ApiResult<List<AiApproval>>> listApprovals(
          {String status = 'pending'}) =>
      respond(status.isEmpty
          ? approvals
          : approvals.where((a) => a.status == status).toList());

  @override
  Future<ApiResult<AiApproval>> approve(String approvalId) {
    final decided = approvals.firstWhere((a) => a.id == approvalId,
        orElse: () => AiApproval(id: approvalId));
    approvals = [
      for (final a in approvals)
        if (a.id != approvalId) a
    ];
    return respond(AiApproval(
      id: decided.id,
      conversationId: decided.conversationId,
      actionType: decided.actionType,
      title: decided.title,
      status: 'approved',
      resultSummary: 'Action executed',
    ));
  }

  @override
  Future<ApiResult<AiApproval>> reject(String approvalId) async {
    final res = await approve(approvalId);
    final a = res.dataOrNull!;
    return ApiSuccess(AiApproval(
      id: a.id,
      conversationId: a.conversationId,
      actionType: a.actionType,
      title: a.title,
      status: 'rejected',
    ));
  }

  @override
  Future<ApiResult<AiMessage?>> sendMessage(
      String conversationId, String content) {
    final list =
        messagesById[conversationId] = [...?messagesById[conversationId]];
    list.add(AiMessage(id: 'm${_seq++}', role: 'user', content: content));
    final reply = AiMessage(
        id: 'm${_seq++}', role: 'assistant', content: 'Reply to: $content');
    list.add(reply);
    return respond(reply);
  }
}

class FakeVoiceRepository extends VoiceRepository with FakeBehaviour {
  FakeVoiceRepository() : super(_unusedApi());

  InterpretedCommand interpreted = const InterpretedCommand(
    intent: 'create_task',
    confidence: 0.9,
    entities: {'title': 'Call Sara'},
  );

  @override
  Future<ApiResult<Transcription>> uploadTranscription({
    required List<int> bytes,
    required String fileName,
    String? language,
  }) =>
      respond(const Transcription(
          id: 't1', status: 'completed', text: 'Call Sara tomorrow'));

  @override
  Future<ApiResult<Transcription>> transcription(String id) =>
      respond(const Transcription(
          id: 't1', status: 'completed', text: 'Call Sara tomorrow'));

  @override
  Future<ApiResult<InterpretedCommand>> interpret(String text) =>
      respond(interpreted);

  List<Transcription> transcriptions = const [];
  final List<String> confirmed = [];

  @override
  Future<ApiResult<List<Transcription>>> listTranscriptions() =>
      respond(transcriptions);

  @override
  Future<ApiResult<VoiceConfirmResult>> confirm({
    required String text,
    required InterpretedCommand interpreted,
    String? transcriptionId,
  }) {
    confirmed.add(text);
    final title = (interpreted.entities['title'] ?? '').toString();
    return respond(VoiceConfirmResult.fromJson({
      'entity': {
        'type': interpreted.intent == 'create_note' ? 'note' : 'task',
        'id': 'created-1',
        'title': title,
      },
    }));
  }

  @override
  Future<ApiResult<void>> linkTranscription(
    String transcriptionId, {
    required String entityType,
    required String entityId,
  }) =>
      respond(null);
}

class FakeAnalyticsRepository extends AnalyticsRepository with FakeBehaviour {
  FakeAnalyticsRepository({this.dashboardData, this.insightsData})
      : super(_unusedApi());

  DashboardData? dashboardData;
  InsightsData? insightsData;

  @override
  Future<ApiResult<DashboardData>> dashboard({DateTime? date}) =>
      respond(dashboardData ?? const DashboardData());

  @override
  Future<ApiResult<InsightsData>> insights({DateTime? from, DateTime? to}) =>
      respond(insightsData ?? const InsightsData());
}

/// Relations fake: no areas by default (fresh account), so area
/// filter chips render nothing and no real request is made.
class FakeRelationsRepository extends RelationsRepository {
  FakeRelationsRepository({this.areas = const []}) : super(null);

  final List<Area> areas;

  @override
  Future<ApiResult<List<Area>>> listAreas() async => ApiSuccess(areas);

  @override
  Future<ApiResult<List<TagItem>>> listTags() async => const ApiSuccess([]);

  @override
  Future<ApiResult<LinksBundle>> links({
    required String type,
    required String id,
  }) async =>
      const ApiSuccess(LinksBundle());

  @override
  Future<ApiResult<List<Backlink>>> backlinks({
    required String type,
    required String id,
  }) async =>
      const ApiSuccess([]);

  @override
  Future<ApiResult<List<ActivityItem>>> activity({
    String? type,
    String? id,
  }) async =>
      const ApiSuccess([]);
}
