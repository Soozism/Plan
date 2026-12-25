import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_result.dart';
import '../../../core/api/decode_helpers.dart';
import '../../../core/config/env.dart';
import '../../../core/di/providers.dart';
import '../domain/ai_conversation.dart';

final aiRepositoryProvider = Provider<AiRepository>(
  (ref) => AiRepository(ref.watch(apiClientProvider)),
);

/// BR-08: `GET/POST /ai/conversations/`,
/// `GET/POST /ai/conversations/{id}/messages/` (synchronous reply:
/// 201 `{user_message, assistant_message}`; no streaming, no runs),
/// `GET /ai/approvals/?status=`, `POST /ai/approvals/{id}/approve|reject/`.
class AiRepository {
  AiRepository(this._api);
  final ApiClient _api;

  Future<ApiResult<Paged<AiConversation>>> listConversations() {
    return fetchAllPages<AiConversation>(
      (p) => _api.get<Paged<AiConversation>>(
        ApiPaths.aiConversations,
        query: {'page': p, 'page_size': maxPageSize},
        decode: (data) =>
            pagedFromData<AiConversation>(data, AiConversation.fromJson),
      ),
    );
  }

  Future<ApiResult<AiConversation>> createConversation({String title = ''}) =>
      _api.post<AiConversation>(
        ApiPaths.aiConversations,
        body: {if (title.trim().isNotEmpty) 'title': title.trim()},
        decode: (d) => AiConversation.fromJson(mapFromData(d)),
      );

  Future<ApiResult<void>> deleteConversation(String id) =>
      _api.delete<void>('${ApiPaths.aiConversations}$id/', decode: (_) {});

  Future<ApiResult<List<AiMessage>>> messages(String conversationId) {
    return fetchAllPages<AiMessage>(
      (p) => _api.get<Paged<AiMessage>>(
        '${ApiPaths.aiConversations}$conversationId/messages/',
        query: {'page': p, 'page_size': maxPageSize},
        decode: (data) => pagedFromData<AiMessage>(data, AiMessage.fromJson),
      ),
    ).then(
      (r) => switch (r) {
        ApiSuccess<Paged<AiMessage>>(:final data) =>
          ApiSuccess<List<AiMessage>>(data.items),
        ApiFailure<Paged<AiMessage>>(:final error) =>
          ApiFailure<List<AiMessage>>(error),
      },
    );
  }

  /// Sends `{content}`; backend replies 201
  /// `{user_message, assistant_message}` — returns the assistant message.
  Future<ApiResult<AiMessage?>> sendMessage(
          String conversationId, String content) =>
      _api.post<AiMessage?>(
        '${ApiPaths.aiConversations}$conversationId/messages/',
        body: {'content': content.trim()},
        decode: (data) {
          if (data is Map && data['assistant_message'] is Map) {
            return AiMessage.fromJson(
                Map<String, dynamic>.from(data['assistant_message'] as Map));
          }
          if (data is Map && data.isNotEmpty) {
            return AiMessage.fromJson(mapFromData(data));
          }
          return null;
        },
      );

  /// Pending approvals (all conversations; filter by conversationId
  /// client-side — the endpoint only filters by `status`).
  Future<ApiResult<List<AiApproval>>> listApprovals(
      {String status = 'pending'}) {
    return fetchAllPages<AiApproval>(
      (p) => _api.get<Paged<AiApproval>>(
        ApiPaths.aiApprovals,
        query: {
          if (status.isNotEmpty) 'status': status,
          'page': p,
          'page_size': maxPageSize,
        },
        decode: (data) => pagedFromData<AiApproval>(data, AiApproval.fromJson),
      ),
    ).then(
      (r) => switch (r) {
        ApiSuccess<Paged<AiApproval>>(:final data) =>
          ApiSuccess<List<AiApproval>>(data.items),
        ApiFailure<Paged<AiApproval>>(:final error) =>
          ApiFailure<List<AiApproval>>(error),
      },
    );
  }

  /// Approving executes the action server-side; the returned approval
  /// carries the execution result to show the user.
  Future<ApiResult<AiApproval>> approve(String approvalId) =>
      _api.post<AiApproval>(
        '${ApiPaths.aiApprovals}$approvalId/approve/',
        decode: (d) => AiApproval.fromJson(mapFromData(d)),
      );

  Future<ApiResult<AiApproval>> reject(String approvalId) =>
      _api.post<AiApproval>(
        '${ApiPaths.aiApprovals}$approvalId/reject/',
        decode: (d) => AiApproval.fromJson(mapFromData(d)),
      );
}
