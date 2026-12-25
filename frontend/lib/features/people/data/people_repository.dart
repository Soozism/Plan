import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_result.dart';
import '../../../core/config/env.dart';
import '../../../core/di/providers.dart';
import '../domain/contact.dart';

final peopleRepositoryProvider = Provider<PeopleRepository>(
  (ref) => PeopleRepository(ref.watch(apiClientProvider)),
);

/// List views the backend supports directly via `is_favorite` / `is_archived`.
enum ContactFilter { all, favorites, archived }

/// Query for `GET /people/contacts/`.
class ContactQuery {
  const ContactQuery({
    this.search,
    this.filter = ContactFilter.all,
    this.areaId,
    this.page = 1,
    this.pageSize = maxPageSize,
  });

  final String? search;
  final ContactFilter filter;
  final String? areaId;

  ContactQuery copyWith({String? areaId, bool clearArea = false}) =>
      ContactQuery(
        search: search,
        filter: filter,
        areaId: clearArea ? null : (areaId ?? this.areaId),
        page: page,
        pageSize: pageSize,
      );
  final int page;
  final int pageSize;

  Map<String, dynamic> toQuery() => {
        if (search != null && search!.trim().isNotEmpty)
          'search': search!.trim(),
        if (filter == ContactFilter.favorites) ...{
          'is_favorite': 'true',
          'is_archived': 'false',
        },
        if (filter == ContactFilter.archived) 'is_archived': 'true',
        if (areaId != null) 'area': areaId,
        'page': page,
        'page_size': clampPageSize(pageSize),
      };
}

Contact _contact(dynamic d) =>
    Contact.fromJson(Map<String, dynamic>.from(d as Map));
ContactGroup _group(dynamic d) =>
    ContactGroup.fromJson(Map<String, dynamic>.from(d as Map));
ContactEvent _event(dynamic d) =>
    ContactEvent.fromJson(Map<String, dynamic>.from(d as Map));
Interaction _interaction(dynamic d) =>
    Interaction.fromJson(Map<String, dynamic>.from(d as Map));
AvailabilityRule _rule(dynamic d) =>
    AvailabilityRule.fromJson(Map<String, dynamic>.from(d as Map));

Paged<Contact> _contactPage(dynamic data) => Paged.fromJson<Contact>(
    Map<String, dynamic>.from(data as Map), Contact.fromJson);
Paged<ContactGroup> _groupPage(dynamic data) => Paged.fromJson<ContactGroup>(
    Map<String, dynamic>.from(data as Map), ContactGroup.fromJson);
Paged<ContactEvent> _eventPage(dynamic data) => Paged.fromJson<ContactEvent>(
    Map<String, dynamic>.from(data as Map), ContactEvent.fromJson);
Paged<Interaction> _interactionPage(dynamic data) =>
    Paged.fromJson<Interaction>(
        Map<String, dynamic>.from(data as Map), Interaction.fromJson);
Paged<AvailabilityRule> _rulePage(dynamic data) =>
    Paged.fromJson<AvailabilityRule>(
        Map<String, dynamic>.from(data as Map), AvailabilityRule.fromJson);

class PeopleRepository {
  PeopleRepository(this._api);
  final ApiClient _api;

  // Contacts -----------------------------------------------------------------

  Future<ApiResult<Paged<Contact>>> listContacts(ContactQuery query,
      {CancelToken? cancelToken}) {
    return _api.get<Paged<Contact>>(
      ApiPaths.contacts,
      query: query.toQuery(),
      cancelToken: cancelToken,
      decode: _contactPage,
    );
  }

  Future<ApiResult<Contact>> getContact(String id) =>
      _api.get<Contact>('${ApiPaths.contacts}$id/', decode: _contact);

  Future<ApiResult<Contact>> createContact(ContactDraft draft) => _api
      .post<Contact>(ApiPaths.contacts, body: draft.toJson(), decode: _contact);

  Future<ApiResult<Contact>> updateContact(
          String id, Map<String, dynamic> patch) =>
      _api.patch<Contact>('${ApiPaths.contacts}$id/',
          body: patch, decode: _contact);

  Future<ApiResult<void>> deleteContact(String id) =>
      _api.delete<void>('${ApiPaths.contacts}$id/', decode: (_) {});

  Future<ApiResult<Contact>> archiveContact(String id) =>
      _api.post<Contact>('${ApiPaths.contacts}$id/archive/', decode: _contact);

  Future<ApiResult<Contact>> unarchiveContact(String id) => _api
      .post<Contact>('${ApiPaths.contacts}$id/unarchive/', decode: _contact);

  // Contact groups -----------------------------------------------------------

  Future<ApiResult<Paged<ContactGroup>>> listGroups({
    String? search,
    int page = 1,
    int pageSize = maxPageSize,
  }) {
    return _api.get<Paged<ContactGroup>>(
      ApiPaths.contactGroups,
      query: {
        'search': search,
        'page': page,
        'page_size': clampPageSize(pageSize),
      },
      decode: _groupPage,
    );
  }

  Future<ApiResult<ContactGroup>> createGroup(ContactGroupDraft draft) =>
      _api.post<ContactGroup>(ApiPaths.contactGroups,
          body: draft.toJson(), decode: _group);

  Future<ApiResult<ContactGroup>> updateGroup(
          String id, ContactGroupDraft draft) =>
      _api.patch<ContactGroup>('${ApiPaths.contactGroups}$id/',
          body: draft.toJson(), decode: _group);

  Future<ApiResult<void>> deleteGroup(String id) =>
      _api.delete<void>('${ApiPaths.contactGroups}$id/', decode: (_) {});

  Future<ApiResult<ContactGroup>> addContactToGroup(
          String groupId, String contactId) =>
      _api.post<ContactGroup>(
        '${ApiPaths.contactGroups}$groupId/add_contact/',
        body: {'contact_id': contactId},
        decode: _group,
      );

  Future<ApiResult<ContactGroup>> removeContactFromGroup(
          String groupId, String contactId) =>
      _api.post<ContactGroup>(
        '${ApiPaths.contactGroups}$groupId/remove_contact/',
        body: {'contact_id': contactId},
        decode: _group,
      );

  // Interactions -------------------------------------------------------------

  /// Full interaction history for the contact detail view: fetches
  /// every page (backend caps page_size at [maxPageSize]).
  Future<ApiResult<Paged<Interaction>>> listInteractions({
    required String contactId,
    int page = 1,
    int pageSize = maxPageSize,
    CancelToken? cancelToken,
  }) {
    return fetchAllPages<Interaction>(
      (p) => _api.get<Paged<Interaction>>(
        ApiPaths.interactions,
        query: {
          'contact_id': contactId,
          'page': p,
          'page_size': clampPageSize(pageSize)
        },
        cancelToken: cancelToken,
        decode: _interactionPage,
      ),
      startPage: page,
    );
  }

  Future<ApiResult<Interaction>> createInteraction(InteractionDraft draft) =>
      _api.post<Interaction>(ApiPaths.interactions,
          body: draft.toJson(), decode: _interaction);

  Future<ApiResult<Interaction>> updateInteraction(
          String id, Map<String, dynamic> patch) =>
      _api.patch<Interaction>('${ApiPaths.interactions}$id/',
          body: patch, decode: _interaction);

  Future<ApiResult<void>> deleteInteraction(String id) =>
      _api.delete<void>('${ApiPaths.interactions}$id/', decode: (_) {});

  // Contact events -----------------------------------------------------------

  /// Full event list for the contact detail view; see [listInteractions].
  /// Previously sent no page_size, so the backend default (20) truncated it.
  Future<ApiResult<Paged<ContactEvent>>> listContactEvents({
    required String contactId,
    int page = 1,
    int pageSize = maxPageSize,
    CancelToken? cancelToken,
  }) {
    return fetchAllPages<ContactEvent>(
      (p) => _api.get<Paged<ContactEvent>>(
        ApiPaths.contactEvents,
        query: {
          'contact_id': contactId,
          'page': p,
          'page_size': clampPageSize(pageSize)
        },
        cancelToken: cancelToken,
        decode: _eventPage,
      ),
      startPage: page,
    );
  }

  Future<ApiResult<ContactEvent>> createContactEvent(ContactEventDraft draft) =>
      _api.post<ContactEvent>(ApiPaths.contactEvents,
          body: draft.toJson(), decode: _event);

  Future<ApiResult<void>> deleteContactEvent(String id) =>
      _api.delete<void>('${ApiPaths.contactEvents}$id/', decode: (_) {});

  // Availability rules -------------------------------------------------------

  /// Full availability-rule list for the contact detail view; see
  /// [listInteractions].
  Future<ApiResult<Paged<AvailabilityRule>>> listAvailabilityRules({
    required String contactId,
    int page = 1,
    int pageSize = maxPageSize,
    CancelToken? cancelToken,
  }) {
    return fetchAllPages<AvailabilityRule>(
      (p) => _api.get<Paged<AvailabilityRule>>(
        ApiPaths.availabilityRules,
        query: {
          'contact_id': contactId,
          'page': p,
          'page_size': clampPageSize(pageSize)
        },
        cancelToken: cancelToken,
        decode: _rulePage,
      ),
      startPage: page,
    );
  }

  Future<ApiResult<AvailabilityRule>> createAvailabilityRule(
          AvailabilityRuleDraft draft) =>
      _api.post<AvailabilityRule>(ApiPaths.availabilityRules,
          body: draft.toJson(), decode: _rule);

  Future<ApiResult<void>> deleteAvailabilityRule(String id) =>
      _api.delete<void>('${ApiPaths.availabilityRules}$id/', decode: (_) {});
}
