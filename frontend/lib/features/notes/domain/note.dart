import '../../../core/api/decode_helpers.dart';
import '../../../core/utils/parsing.dart';
import '../../relations/domain/relations.dart';

/// BR-05 note. Backend wire field for the text is `content`
/// (`is_archived` is read-only; archive via the action endpoints).
class Note {
  const Note({
    required this.id,
    this.title = '',
    this.body = '',
    this.folderId,
    this.tagIds = const [],
    this.isPinned = false,
    this.isArchived = false,
    this.areaId,
    this.areaName,
    this.areaColor,
    this.rollup,
    this.createdAt,
    this.updatedAt,
    this.paraBucket = 'inbox',
    this.templateType,
    this.projectId,
  });

  final String id;
  final String title;
  final String body;
  final String? folderId;
  final List<String> tagIds;
  final String? areaId;
  final String? areaName;
  final String? areaColor;
  final Rollup? rollup;

  /// Phase 2 PARA bucket (56) + template origin (57).
  final String paraBucket;
  final String? templateType;
  final String? projectId;
  final bool isPinned;
  final bool isArchived;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Note copyWith({
    String? title,
    String? body,
    String? folderId,
    bool clearFolder = false,
    List<String>? tagIds,
    bool? isPinned,
    bool? isArchived,
    DateTime? updatedAt,
  }) =>
      Note(
        id: id,
        title: title ?? this.title,
        body: body ?? this.body,
        folderId: clearFolder ? null : (folderId ?? this.folderId),
        tagIds: tagIds ?? this.tagIds,
        isPinned: isPinned ?? this.isPinned,
        isArchived: isArchived ?? this.isArchived,
        areaId: areaId,
        areaName: areaName,
        areaColor: areaColor,
        rollup: rollup,
        paraBucket: paraBucket,
        templateType: templateType,
        projectId: projectId,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  factory Note.fromJson(Map<String, dynamic> json) {
    final (areaId, areaName, areaColor) = areaFieldsFromJson(json);
    return Note(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      body: (firstOf(json, ['body', 'content']) ?? '').toString(),
      folderId: stringOrNull(firstOf(json, ['folder_id', 'folder'])),
      tagIds: stringIdList(firstOf(json, ['tag_ids', 'tags'])),
      isPinned: boolOr(firstOf(json, ['is_pinned', 'pinned'])),
      isArchived: boolOr(firstOf(json, ['is_archived', 'archived'])),
      areaId: areaId,
      areaName: areaName,
      areaColor: areaColor,
      rollup: Rollup.fromJsonOrNull(json['rollup']),
      paraBucket:
          stringOrNull(json['para_bucket'] ?? json['bucket']) ?? 'inbox',
      templateType: stringOrNull(json['template_type'] ?? json['template']),
      projectId: stringOrNull(json['project_id'] ?? json['project']),
      createdAt: parseApiDateTime(json['created_at']),
      updatedAt: parseApiDateTime(json['updated_at']),
    );
  }
}

class NoteFolder {
  const NoteFolder({required this.id, this.name = '', this.noteCount});

  final String id;
  final String name;
  final int? noteCount;

  factory NoteFolder.fromJson(Map<String, dynamic> json) => NoteFolder(
        id: (json['id'] ?? '').toString(),
        name: (firstOf(json, ['name', 'title']) ?? '').toString(),
        noteCount:
            intOrNull(firstOf(json, ['note_count', 'notes_count', 'count'])),
      );
}

class NoteVersion {
  const NoteVersion({
    required this.id,
    this.version = 0,
    this.title = '',
    this.body = '',
    this.createdAt,
  });

  final String id;
  final int version;
  final String title;
  final String body;
  final DateTime? createdAt;

  factory NoteVersion.fromJson(Map<String, dynamic> json) => NoteVersion(
        id: (json['id'] ?? '').toString(),
        version: intOrNull(
                firstOf(json, ['version', 'version_number', 'revision'])) ??
            0,
        title: (json['title'] ?? '').toString(),
        body: (firstOf(json, ['body', 'content']) ?? '').toString(),
        createdAt: parseApiDateTime(firstOf(json, ['created_at', 'saved_at'])),
      );
}

class NoteDraft {
  const NoteDraft({
    this.title = '',
    this.body = '',
    this.folderId,
    this.tagIds = const [],
    this.isPinned = false,
    this.isArchived = false,
    this.areaId,
    this.paraBucket,
    this.templateType,
    this.projectId,
    this.goalId,
    this.contactId,
  });

  final String title;
  final String body;
  final String? folderId;
  final List<String> tagIds;
  final String? areaId;
  final bool isPinned;
  final bool isArchived;
  final String? paraBucket;
  final String? templateType;
  final String? projectId;
  final String? goalId;
  final String? contactId;

  Map<String, dynamic> toJson() => {
        'title': title.trim(),
        'content': body,
        'folder_id': folderId,
        'tag_ids': tagIds,
        'is_pinned': isPinned,
        'area_id': areaId,
        if (paraBucket != null) 'para_bucket': paraBucket,
        if (templateType != null) 'template_type': templateType,
        if (projectId != null) 'project_id': projectId,
        if (goalId != null) 'goal_id': goalId,
        if (contactId != null) 'contact_id': contactId,
      };
}

class NotesQuery {
  const NotesQuery({
    this.search = '',
    this.folderId,
    this.pinned,
    this.archived,
    this.tagIds = const [],
    this.paraBucket,
    this.areaId,
  });

  final String search;
  final String? folderId;
  final bool? pinned;
  final bool? archived;
  final List<String> tagIds;
  final String? paraBucket;
  final String? areaId;

  @override
  bool operator ==(Object other) =>
      other is NotesQuery &&
      other.search == search &&
      other.folderId == folderId &&
      other.pinned == pinned &&
      other.archived == archived &&
      other.tagIds.join(',') == tagIds.join(',') &&
      other.paraBucket == paraBucket &&
      other.areaId == areaId;

  @override
  int get hashCode => Object.hash(
      search, folderId, pinned, archived, tagIds.join(','), paraBucket, areaId);
}
