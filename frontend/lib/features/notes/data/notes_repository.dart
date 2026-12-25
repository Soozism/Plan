import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_result.dart';
import '../../../core/api/decode_helpers.dart';
import '../../../core/config/env.dart';
import '../../../core/di/providers.dart';
import '../domain/note.dart';

final notesRepositoryProvider = Provider<NotesRepository>(
  (ref) => NotesRepository(ref.watch(apiClientProvider)),
);

Note _note(dynamic d) => Note.fromJson(mapFromData(d));
NoteFolder _folder(dynamic d) => NoteFolder.fromJson(mapFromData(d));

/// BR-05: `GET/POST /notes/`, `GET/PATCH/DELETE /notes/{id}/`,
/// `GET /notes/{id}/versions/`, folders under `/notes/folders/`,
/// filters `?pinned&archived&tag_ids&folder_id&search`.
class NotesRepository {
  NotesRepository(this._api);
  final ApiClient _api;

  Future<ApiResult<Paged<Note>>> listNotes(NotesQuery query) {
    return fetchAllPages<Note>(
      (p) => _api.get<Paged<Note>>(
        ApiPaths.notes,
        query: {
          if (query.search.trim().isNotEmpty) 'search': query.search.trim(),
          if (query.folderId != null) 'folder_id': query.folderId,
          if (query.pinned != null) 'pinned': query.pinned,
          if (query.archived != null) 'archived': query.archived,
          if (query.tagIds.isNotEmpty) 'tag_ids': query.tagIds.join(','),
          if (query.paraBucket != null) 'para_bucket': query.paraBucket,
          if (query.areaId != null) 'area': query.areaId,
          'page': p,
          'page_size': maxPageSize,
        },
        decode: (data) => pagedFromData<Note>(data, Note.fromJson),
      ),
    );
  }

  Future<ApiResult<Note>> getNote(String id) =>
      _api.get<Note>('${ApiPaths.notes}$id/', decode: _note);

  Future<ApiResult<Note>> createNote(NoteDraft draft) =>
      _api.post<Note>(ApiPaths.notes, body: draft.toJson(), decode: _note);

  Future<ApiResult<Note>> updateNote(String id, Map<String, dynamic> patch) =>
      _api.patch<Note>('${ApiPaths.notes}$id/', body: patch, decode: _note);

  /// One of `pin`, `unpin`, `archive`, `unarchive`
  /// (`POST /notes/{id}/{action}/`); `is_archived` is read-only on PATCH.
  Future<ApiResult<Note>> runNoteAction(String id, String action) =>
      _api.post<Note>('${ApiPaths.notes}$id/$action/', decode: _note);

  Future<ApiResult<void>> deleteNote(String id) =>
      _api.delete<void>('${ApiPaths.notes}$id/', decode: (_) {});

  Future<ApiResult<List<NoteVersion>>> noteVersions(String id) =>
      _api.get<List<NoteVersion>>(
        '${ApiPaths.notes}$id/versions/',
        decode: (data) => mapListFromData(data)
            .map(NoteVersion.fromJson)
            .toList(growable: false),
      );

  Future<ApiResult<List<NoteFolder>>> listFolders() =>
      _api.get<List<NoteFolder>>(
        ApiPaths.noteFolders,
        query: {'page_size': maxPageSize},
        decode: (data) => mapListFromData(data)
            .map(NoteFolder.fromJson)
            .toList(growable: false),
      );

  Future<ApiResult<NoteFolder>> createFolder(String name) =>
      _api.post<NoteFolder>(
        ApiPaths.noteFolders,
        body: {'name': name.trim()},
        decode: _folder,
      );

  Future<ApiResult<NoteFolder>> renameFolder(String id, String name) =>
      _api.patch<NoteFolder>(
        '${ApiPaths.noteFolders}$id/',
        body: {'name': name.trim()},
        decode: _folder,
      );

  Future<ApiResult<void>> deleteFolder(String id) =>
      _api.delete<void>('${ApiPaths.noteFolders}$id/', decode: (_) {});
}
