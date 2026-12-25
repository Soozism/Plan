import '../../../core/api/decode_helpers.dart';
import '../../../core/utils/parsing.dart';
import '../../phase5/domain/phase5.dart' show citationsFrom;
import '../../relations/domain/relations.dart' show EntityRef;

/// BR-08 AI shapes. Aliases: message `content|body|text`,
/// role `role|sender` (`user|assistant|system|tool`).
class AiConversation {
  const AiConversation({
    required this.id,
    this.title = '',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory AiConversation.fromJson(Map<String, dynamic> json) => AiConversation(
        id: (json['id'] ?? '').toString(),
        title: (firstOf(json, ['title', 'name']) ?? '').toString(),
        createdAt: parseApiDateTime(json['created_at']),
        updatedAt: parseApiDateTime(json['updated_at']),
      );
}

class AiApproval {
  const AiApproval({
    required this.id,
    this.conversationId,
    this.actionType = '',
    this.title = '',
    this.detail = '',
    this.status = 'pending',
    this.resultSummary = '',
    this.resultEntity,
    this.decidedAt,
  });

  final String id;
  final String? conversationId;
  final String actionType;
  final String title;
  final String detail;
  final String status;

  /// Outcome of executing the approved action (phase 5): human summary
  /// plus the entity it created/touched, when the backend reports one.
  final String resultSummary;
  final EntityRef? resultEntity;
  final DateTime? decidedAt;

  bool get isPending => status == 'pending' || status == 'requested';
  bool get isExecuted =>
      status == 'approved' || status == 'executed' || status == 'completed';
  bool get isRejected => status == 'rejected' || status == 'denied';

  factory AiApproval.fromJson(Map<String, dynamic> json) => AiApproval(
        id: (json['id'] ?? '').toString(),
        conversationId: stringOrNull(json['conversation_id']),
        actionType: (json['action_type'] ?? '').toString(),
        title: (firstOf(json, ['title', 'action', 'tool_name', 'name']) ?? '')
            .toString(),
        detail: (firstOf(json, ['detail', 'description', 'summary']) ?? '')
            .toString(),
        status: (json['status'] ?? 'pending').toString(),
        resultSummary: () {
          final result = json['result'] ?? json['execution_result'];
          if (result is Map) {
            return (firstOf(Map<String, dynamic>.from(result),
                        ['summary', 'message', 'detail', 'title']) ??
                    '')
                .toString();
          }
          return (firstOf(json, ['result_summary', 'result_message']) ??
                  (result is String ? result : ''))
              .toString();
        }(),
        resultEntity: () {
          final refs = citationsFrom(json);
          return refs.isEmpty ? null : refs.first;
        }(),
        decidedAt: parseApiDateTime(
            firstOf(json, ['decided_at', 'executed_at', 'updated_at'])),
      );
}

class AiMessage {
  const AiMessage({
    required this.id,
    this.conversationId,
    this.role = 'assistant',
    this.content = '',
    this.provider,
    this.model,
    this.createdAt,
    this.citations = const [],
  });

  final String id;
  final String? conversationId;
  final String role;
  final String content;
  final String? provider;
  final String? model;
  final DateTime? createdAt;

  /// Entities the answer cites (phase 5); rendered as navigating chips.
  final List<EntityRef> citations;

  bool get isUser => role == 'user' || role == 'human';

  factory AiMessage.fromJson(Map<String, dynamic> json) {
    // POST returns `{user_message, assistant_message}`; a bare message
    // object is also accepted.
    final inner = json['assistant_message'] ?? json['message'];
    final map = inner is Map ? Map<String, dynamic>.from(inner) : json;
    return AiMessage(
      id: (map['id'] ?? '').toString(),
      conversationId: stringOrNull(map['conversation_id']),
      role: (firstOf(map, ['role', 'sender']) ?? 'assistant').toString(),
      content: (firstOf(map, ['content', 'body', 'text']) ?? '').toString(),
      provider: stringOrNull(map['provider']),
      model: stringOrNull(map['model']),
      createdAt: parseApiDateTime(map['created_at']),
      citations: citationsFrom(map),
    );
  }
}
