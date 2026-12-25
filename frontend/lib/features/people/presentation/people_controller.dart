import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_result.dart';
import '../../../core/errors/app_error.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/people_repository.dart';
import '../domain/contact.dart';

class PeopleListState {
  const PeopleListState({
    required this.items,
    required this.total,
    required this.page,
    required this.hasNext,
    required this.query,
  });

  final List<Contact> items;
  final int total;
  final int page;
  final bool hasNext;
  final ContactQuery query;
}

/// Server state for the People list: one fetch path, explicit refresh after
/// mutations.
class PeopleController extends AsyncNotifier<PeopleListState> {
  ContactQuery _query = const ContactQuery();

  @override
  Future<PeopleListState> build() async {
    ref.watch(sessionEpochProvider);
    return _fetch(_query);
  }

  PeopleRepository get _repo => ref.read(peopleRepositoryProvider);

  Future<PeopleListState> _fetch(ContactQuery q) async {
    final res = await _repo.listContacts(q);
    switch (res) {
      case ApiSuccess(:final data):
        return PeopleListState(
          items: data.items,
          total: data.total,
          page: data.page,
          hasNext: data.hasNext,
          query: q,
        );
      case ApiFailure(:final error):
        throw error;
    }
  }

  Future<void> applyFilter(ContactQuery query) async {
    _query = query;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetch(_query));
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(() => _fetch(_query));
  }

  String? get areaId => _query.areaId;

  Future<void> setAreaFilter(String? areaId) =>
      applyFilter(_query.copyWith(areaId: areaId, clearArea: areaId == null));
}

final peopleControllerProvider =
    AsyncNotifierProvider<PeopleController, PeopleListState>(
        PeopleController.new);

/// Everything the detail page renders: contact plus its history, events and
/// weekly availability rules.
class ContactDetailData {
  const ContactDetailData({
    required this.contact,
    required this.interactions,
    required this.events,
    required this.rules,
  });

  final Contact contact;
  final List<Interaction> interactions;
  final List<ContactEvent> events;
  final List<AvailabilityRule> rules;
}

T _must<T>(ApiResult<T> result) => switch (result) {
      ApiSuccess(:final data) => data,
      ApiFailure(:final error) => throw error,
    };

final contactDetailProvider = FutureProvider.autoDispose
    .family<ContactDetailData, String>((ref, contactId) async {
  ref.watch(sessionEpochProvider);
  final repo = ref.read(peopleRepositoryProvider);
  final contact = _must(await repo.getContact(contactId));
  final interactions = _must(await repo.listInteractions(contactId: contactId));
  final events = _must(await repo.listContactEvents(contactId: contactId));
  final rules = _must(await repo.listAvailabilityRules(contactId: contactId));
  return ContactDetailData(
    contact: contact,
    interactions: interactions.items,
    events: events.items,
    rules: rules.items,
  );
});

// Contact mutations -----------------------------------------------------------

Future<AppError?> saveContact(WidgetRef ref,
    {Contact? existing, required ContactDraft draft}) async {
  final repo = ref.read(peopleRepositoryProvider);
  final res = existing == null
      ? await repo.createContact(draft)
      : await repo.updateContact(existing.id, draft.toJson());
  if (res.errorOrNull != null) {
    return res.errorOrNull;
  }
  await ref.read(peopleControllerProvider.notifier).refresh();
  if (existing != null) {
    ref.invalidate(contactDetailProvider(existing.id));
  }
  return null;
}

Future<AppError?> deleteContact(WidgetRef ref, String id) async {
  final res = await ref.read(peopleRepositoryProvider).deleteContact(id);
  if (res.errorOrNull != null) {
    return res.errorOrNull;
  }
  await ref.read(peopleControllerProvider.notifier).refresh();
  return null;
}

Future<AppError?> setContactArchived(WidgetRef ref, String id,
    {required bool archived}) async {
  final repo = ref.read(peopleRepositoryProvider);
  final res = archived
      ? await repo.archiveContact(id)
      : await repo.unarchiveContact(id);
  if (res.errorOrNull != null) {
    return res.errorOrNull;
  }
  ref.invalidate(contactDetailProvider(id));
  await ref.read(peopleControllerProvider.notifier).refresh();
  return null;
}

Future<AppError?> toggleContactFavorite(WidgetRef ref, Contact contact) async {
  final res = await ref
      .read(peopleRepositoryProvider)
      .updateContact(contact.id, {'is_favorite': !contact.isFavorite});
  if (res.errorOrNull != null) {
    return res.errorOrNull;
  }
  ref.invalidate(contactDetailProvider(contact.id));
  await ref.read(peopleControllerProvider.notifier).refresh();
  return null;
}

// Interaction mutations -------------------------------------------------------

Future<AppError?> saveInteraction(
  WidgetRef ref, {
  required String contactId,
  Interaction? existing,
  required InteractionDraft draft,
}) async {
  final repo = ref.read(peopleRepositoryProvider);
  final res = existing == null
      ? await repo.createInteraction(draft)
      : await repo.updateInteraction(existing.id, draft.toUpdateJson());
  if (res.errorOrNull != null) {
    return res.errorOrNull;
  }
  ref.invalidate(contactDetailProvider(contactId));
  return null;
}

Future<AppError?> deleteInteraction(
  WidgetRef ref, {
  required String contactId,
  required String interactionId,
}) async {
  final res =
      await ref.read(peopleRepositoryProvider).deleteInteraction(interactionId);
  if (res.errorOrNull != null) {
    return res.errorOrNull;
  }
  ref.invalidate(contactDetailProvider(contactId));
  return null;
}

// Event mutations -------------------------------------------------------------

Future<AppError?> saveContactEvent(
  WidgetRef ref, {
  required String contactId,
  required ContactEventDraft draft,
}) async {
  final res =
      await ref.read(peopleRepositoryProvider).createContactEvent(draft);
  if (res.errorOrNull != null) {
    return res.errorOrNull;
  }
  ref.invalidate(contactDetailProvider(contactId));
  return null;
}

Future<AppError?> deleteContactEvent(
  WidgetRef ref, {
  required String contactId,
  required String eventId,
}) async {
  final res =
      await ref.read(peopleRepositoryProvider).deleteContactEvent(eventId);
  if (res.errorOrNull != null) {
    return res.errorOrNull;
  }
  ref.invalidate(contactDetailProvider(contactId));
  return null;
}

// Availability mutations ------------------------------------------------------

Future<AppError?> saveAvailabilityRule(
  WidgetRef ref, {
  required String contactId,
  required AvailabilityRuleDraft draft,
}) async {
  final res =
      await ref.read(peopleRepositoryProvider).createAvailabilityRule(draft);
  if (res.errorOrNull != null) {
    return res.errorOrNull;
  }
  ref.invalidate(contactDetailProvider(contactId));
  return null;
}

Future<AppError?> deleteAvailabilityRule(
  WidgetRef ref, {
  required String contactId,
  required String ruleId,
}) async {
  final res =
      await ref.read(peopleRepositoryProvider).deleteAvailabilityRule(ruleId);
  if (res.errorOrNull != null) {
    return res.errorOrNull;
  }
  ref.invalidate(contactDetailProvider(contactId));
  return null;
}
