import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_result.dart';
import '../../../core/errors/app_error.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/ai_repository.dart';
import '../domain/ai_conversation.dart';

T _unwrap<T>(ApiResult<T> res) => switch (res) {
      ApiSuccess(:final data) => data,
      ApiFailure(:final error) => throw error,
    };

class AiConversationsController extends AsyncNotifier<List<AiConversation>> {
  @override
  Future<List<AiConversation>> build() async {
    ref.watch(sessionEpochProvider);
    return _fetch();
  }

  Future<List<AiConversation>> _fetch() async =>
      _unwrap(await ref.read(aiRepositoryProvider).listConversations()).items;

  Future<void> refresh() async {
    state = await AsyncValue.guard(_fetch);
  }
}

final aiConversationsControllerProvider =
    AsyncNotifierProvider<AiConversationsController, List<AiConversation>>(
  AiConversationsController.new,
);

/// Pending approvals for one conversation (`GET /ai/approvals/?status=pending`,
/// filtered client-side by conversation_id).
final aiApprovalsProvider = FutureProvider.autoDispose
    .family<List<AiApproval>, String>((ref, id) async {
  ref.watch(sessionEpochProvider);
  final all = _unwrap(await ref.read(aiRepositoryProvider).listApprovals());
  return all.where((a) => a.conversationId == id).toList(growable: false);
});

final aiMessagesProvider =
    FutureProvider.autoDispose.family<List<AiMessage>, String>((ref, id) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(await ref.read(aiRepositoryProvider).messages(id));
});

Future<(AiConversation?, AppError?)> createAiConversation(
  WidgetRef ref, {
  String title = '',
}) async {
  final res =
      await ref.read(aiRepositoryProvider).createConversation(title: title);
  if (res.errorOrNull != null) return (null, res.errorOrNull);
  await ref.read(aiConversationsControllerProvider.notifier).refresh();
  return (res.dataOrNull, null);
}

Future<AppError?> deleteAiConversation(WidgetRef ref, String id) async {
  final res = await ref.read(aiRepositoryProvider).deleteConversation(id);
  if (res.errorOrNull != null) return res.errorOrNull;
  await ref.read(aiConversationsControllerProvider.notifier).refresh();
  return null;
}

/// Sends a message, then refetches the thread so user + assistant
/// messages (and any approval requests) come from the server verbatim.
Future<AppError?> sendAiMessage(
  WidgetRef ref,
  String conversationId,
  String content,
) async {
  final res =
      await ref.read(aiRepositoryProvider).sendMessage(conversationId, content);
  if (res.errorOrNull != null) return res.errorOrNull;
  ref.invalidate(aiMessagesProvider(conversationId));
  ref.invalidate(aiApprovalsProvider(conversationId));
  // Title is auto-derived from the first message server-side.
  await ref.read(aiConversationsControllerProvider.notifier).refresh();
  try {
    await ref.read(aiMessagesProvider(conversationId).future);
  } on Object {
    // The thread AsyncRegion renders the failure.
  }
  return null;
}

Future<(AiApproval?, AppError?)> decideAiApproval(
  WidgetRef ref, {
  String? conversationId,
  required String approvalId,
  required bool approve,
}) async {
  final repo = ref.read(aiRepositoryProvider);
  final res =
      approve ? await repo.approve(approvalId) : await repo.reject(approvalId);
  if (res.errorOrNull != null) return (null, res.errorOrNull);
  if (conversationId != null) {
    ref.invalidate(aiApprovalsProvider(conversationId));
    ref.invalidate(aiMessagesProvider(conversationId));
  }
  ref.invalidate(allAiApprovalsProvider);
  return (res.dataOrNull, null);
}

/// Every approval (pending + decided with results) for the approvals page.
final allAiApprovalsProvider =
    FutureProvider.autoDispose<List<AiApproval>>((ref) async {
  ref.watch(sessionEpochProvider);
  return _unwrap(
      await ref.read(aiRepositoryProvider).listApprovals(status: ''));
});
