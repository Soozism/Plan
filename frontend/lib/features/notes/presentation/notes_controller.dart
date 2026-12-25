import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_result.dart';
import '../../../core/errors/app_error.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/notes_repository.dart';
import '../domain/note.dart';

T unwrap<T>(ApiResult<T> res) => switch (res) {
      ApiSuccess(:final data) => data,
      ApiFailure(:final error) => throw error,
    };

class NotesListState {
  const NotesListState({
    required this.items,
    required this.total,
    required this.query,
  });

  final List<Note> items;
  final int total;
  final NotesQuery query;
}

class NotesController extends AsyncNotifier<NotesListState> {
  NotesQuery _query = const NotesQuery(archived: false);

  NotesQuery get query => _query;

  @override
  Future<NotesListState> build() async {
    ref.watch(sessionEpochProvider);
    return _fetch(_query);
  }

  Future<NotesListState> _fetch(NotesQuery q) async {
    final data = unwrap(await ref.read(notesRepositoryProvider).listNotes(q));
    // Pinned first, then most recently updated (stable regardless of
    // backend ordering).
    final items = [...data.items]..sort((a, b) {
        if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
        final au = a.updatedAt, bu = b.updatedAt;
        if (au == null || bu == null) return 0;
        return bu.compareTo(au);
      });
    return NotesListState(items: items, total: data.total, query: q);
  }

  Future<void> applyQuery(NotesQuery q) async {
    _query = q;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetch(q));
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(() => _fetch(_query));
  }
}

final notesControllerProvider =
    AsyncNotifierProvider<NotesController, NotesListState>(NotesController.new);

final noteFoldersProvider = FutureProvider.autoDispose<List<NoteFolder>>((
  ref,
) async {
  ref.watch(sessionEpochProvider);
  return unwrap(await ref.read(notesRepositoryProvider).listFolders());
});

final noteDetailProvider = FutureProvider.autoDispose.family<Note, String>((
  ref,
  id,
) async {
  ref.watch(sessionEpochProvider);
  return unwrap(await ref.read(notesRepositoryProvider).getNote(id));
});

final noteVersionsProvider = FutureProvider.autoDispose
    .family<List<NoteVersion>, String>((ref, id) async {
  ref.watch(sessionEpochProvider);
  return unwrap(await ref.read(notesRepositoryProvider).noteVersions(id));
});

// Mutations -------------------------------------------------------------------

Future<(Note?, AppError?)> createNote(WidgetRef ref, NoteDraft draft) async {
  final res = await ref.read(notesRepositoryProvider).createNote(draft);
  if (res.errorOrNull != null) return (null, res.errorOrNull);
  await ref.read(notesControllerProvider.notifier).refresh();
  return (res.dataOrNull, null);
}

Future<AppError?> patchNote(
  WidgetRef ref,
  String id,
  Map<String, dynamic> patch, {
  bool refreshList = true,
}) async {
  final res = await ref.read(notesRepositoryProvider).updateNote(id, patch);
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(noteDetailProvider(id));
  if (refreshList) await ref.read(notesControllerProvider.notifier).refresh();
  return null;
}

Future<AppError?> runNoteAction(WidgetRef ref, String id, String action) async {
  final res = await ref.read(notesRepositoryProvider).runNoteAction(id, action);
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(noteDetailProvider(id));
  await ref.read(notesControllerProvider.notifier).refresh();
  return null;
}

Future<AppError?> deleteNote(WidgetRef ref, String id) async {
  final res = await ref.read(notesRepositoryProvider).deleteNote(id);
  if (res.errorOrNull != null) return res.errorOrNull;
  await ref.read(notesControllerProvider.notifier).refresh();
  return null;
}

Future<AppError?> createNoteFolder(WidgetRef ref, String name) async {
  final res = await ref.read(notesRepositoryProvider).createFolder(name);
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(noteFoldersProvider);
  return null;
}
