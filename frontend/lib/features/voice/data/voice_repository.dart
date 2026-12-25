import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_result.dart';
import '../../../core/api/decode_helpers.dart';
import '../../../core/config/env.dart';
import '../../../core/di/providers.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/voice.dart';

final voiceRepositoryProvider = Provider<VoiceRepository>(
  (ref) => VoiceRepository(ref.watch(apiClientProvider)),
);

/// BR-09: `POST /voice/transcriptions/` (multipart, file field `file`),
/// `GET /voice/transcriptions/{id}/`, `POST /voice/commands/interpret/`
/// with `{text}`.
class VoiceRepository {
  VoiceRepository(this._api);
  final ApiClient _api;

  Future<ApiResult<Transcription>> uploadTranscription({
    required List<int> bytes,
    required String fileName,
    String? language,
  }) =>
      _api.postMultipart<Transcription>(
        ApiPaths.voiceTranscriptions,
        fileBytes: bytes,
        fileName: fileName,
        fileField: 'file',
        fields: {if (language != null) 'language': language},
        decode: (d) => Transcription.fromJson(mapFromData(d)),
      );

  Future<ApiResult<Transcription>> transcription(String id) =>
      _api.get<Transcription>(
        '${ApiPaths.voiceTranscriptions}$id/',
        decode: (d) => Transcription.fromJson(mapFromData(d)),
      );

  Future<ApiResult<InterpretedCommand>> interpret(String text) =>
      _api.post<InterpretedCommand>(
        ApiPaths.voiceInterpret,
        body: {'text': text.trim()},
        decode: (d) => InterpretedCommand.fromJson(mapFromData(d)),
      );

  Future<ApiResult<List<Transcription>>> listTranscriptions() {
    return fetchAllPages<Transcription>(
      (p) => _api.get<Paged<Transcription>>(
        ApiPaths.voiceTranscriptions,
        query: {'page': p, 'page_size': maxPageSize},
        decode: (data) =>
            pagedFromData<Transcription>(data, Transcription.fromJson),
      ),
    ).then(
      (r) => switch (r) {
        ApiSuccess<Paged<Transcription>>(:final data) =>
          ApiSuccess<List<Transcription>>(data.items),
        ApiFailure<Paged<Transcription>>(:final error) =>
          ApiFailure<List<Transcription>>(error),
      },
    );
  }

  /// Confirm creates the interpreted entity server-side and links it
  /// to the transcription. Callers fall back to creating through the
  /// owning module when this endpoint is absent.
  Future<ApiResult<VoiceConfirmResult>> confirm({
    required String text,
    required InterpretedCommand interpreted,
    String? transcriptionId,
  }) =>
      _api.post<VoiceConfirmResult>(
        ApiPaths.voiceConfirm,
        body: {
          'text': text.trim(),
          'intent': interpreted.intent,
          'entities': interpreted.entities,
          if (transcriptionId != null) 'transcription_id': transcriptionId,
        },
        decode: (d) => VoiceConfirmResult.fromJson(mapFromData(d)),
      );

  /// Best-effort link of a transcription to the entity it created.
  Future<ApiResult<void>> linkTranscription(
    String transcriptionId, {
    required String entityType,
    required String entityId,
  }) =>
      _api.post<void>(
        ApiPaths.voiceTranscriptionLink(transcriptionId),
        body: {'entity_type': entityType, 'entity_id': entityId},
        decode: (_) {},
      );
}

final transcriptionsProvider =
    FutureProvider.autoDispose<List<Transcription>>((ref) async {
  ref.watch(sessionEpochProvider);
  final res = await ref.read(voiceRepositoryProvider).listTranscriptions();
  return switch (res) {
    ApiSuccess(:final data) => data,
    ApiFailure(:final error) => throw error,
  };
});
