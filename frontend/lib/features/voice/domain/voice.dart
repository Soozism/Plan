import '../../../core/api/decode_helpers.dart';
import '../../../core/utils/parsing.dart';
import '../../phase5/domain/phase5.dart' show citationsFrom;
import '../../relations/domain/relations.dart' show EntityRef;

/// BR-09 voice shapes: transcription `{id,status,text}`, interpret
/// result `{intent, confidence?, entities?, action?, status?, message?}`.
class Transcription {
  const Transcription({
    required this.id,
    this.status = 'pending',
    this.text = '',
    this.language,
    this.createdAt,
    this.error,
    this.statusReason,
    this.linkedEntity,
    this.provider = '',
  });

  final String id;
  final String status;
  final String text;
  final String? language;
  final DateTime? createdAt;
  final String? error;
  final String? statusReason;

  /// Note/task this transcription created or is attached to (phase 5).
  final EntityRef? linkedEntity;
  final String provider;

  bool get isTerminal => const {
        'completed',
        'complete',
        'done',
        'failed',
        'error'
      }.contains(status);
  bool get isFailed => status == 'failed' || status == 'error';

  factory Transcription.fromJson(Map<String, dynamic> json) => Transcription(
        id: (json['id'] ?? '').toString(),
        status: (json['status'] ?? 'pending').toString(),
        text:
            (firstOf(json, ['text', 'transcript', 'content']) ?? '').toString(),
        language: stringOrNull(json['language']),
        createdAt: parseApiDateTime(json['created_at']),
        error: stringOrNull(firstOf(json, ['error', 'error_message'])),
        statusReason: stringOrNull(json['status_reason']),
        linkedEntity: () {
          final refs = citationsFrom(json);
          return refs.isEmpty ? null : refs.first;
        }(),
        provider: (firstOf(json, ['provider', 'stt_provider', 'mode']) ?? '')
            .toString(),
      );
}

class InterpretedCommand {
  const InterpretedCommand({
    this.intent = '',
    this.confidence,
    this.entities = const {},
    this.action,
    this.status,
    this.message = '',
    this.raw = const {},
  });

  final String intent;
  final double? confidence;
  final Map<String, dynamic> entities;
  final String? action;
  final String? status;
  final String message;
  final Map<String, dynamic> raw;

  factory InterpretedCommand.fromJson(Map<String, dynamic> json) {
    final inner = json['command'] ?? json['result'] ?? json['interpretation'];
    final map = inner is Map ? Map<String, dynamic>.from(inner) : json;
    final rawEntities = map['entities'] ?? map['slots'] ?? map['parameters'];
    return InterpretedCommand(
      intent:
          (firstOf(map, ['intent', 'action_type', 'type']) ?? '').toString(),
      confidence: doubleOrNull(map['confidence']),
      entities: rawEntities is Map
          ? Map<String, dynamic>.from(rawEntities)
          : const {},
      action: stringOrNull(firstOf(map, ['action', 'suggested_action'])),
      status: stringOrNull(map['status']),
      message: (firstOf(map, ['message', 'summary', 'description']) ?? '')
          .toString(),
      raw: map,
    );
  }
}

/// Result of confirming an interpreted voice command: the created
/// entity, linked back to the transcription when one exists.
class VoiceConfirmResult {
  const VoiceConfirmResult(
      {this.entity, this.message = '', this.raw = const {}});

  final EntityRef? entity;
  final String message;
  final Map<String, dynamic> raw;

  factory VoiceConfirmResult.fromJson(Map<String, dynamic> json) {
    final refs = citationsFrom(json);
    return VoiceConfirmResult(
      entity: refs.isEmpty ? null : refs.first,
      message:
          (firstOf(json, ['message', 'summary', 'detail']) ?? '').toString(),
      raw: json,
    );
  }
}
