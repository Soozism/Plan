import '../../../core/utils/parsing.dart';
import '../../relations/domain/relations.dart';

enum RelationshipType {
  family('family'),
  friend('friend'),
  colleague('colleague'),
  client('client'),
  vendor('vendor'),
  other('other');

  const RelationshipType(this.wire);
  final String wire;

  static RelationshipType fromWire(String? value) => RelationshipType.values
      .firstWhere((e) => e.wire == value, orElse: () => RelationshipType.other);
}

enum AvailabilityType {
  free('free'),
  busy('busy'),
  unknown('unknown');

  const AvailabilityType(this.wire);
  final String wire;

  static AvailabilityType fromWire(String? value) =>
      AvailabilityType.values.firstWhere((e) => e.wire == value,
          orElse: () => AvailabilityType.unknown);
}

enum ContactEventType {
  meeting('meeting'),
  appointment('appointment'),
  workSchedule('work_schedule'),
  personalEvent('personal_event'),
  holiday('holiday'),
  other('other');

  const ContactEventType(this.wire);
  final String wire;

  static ContactEventType fromWire(String? value) => ContactEventType.values
      .firstWhere((e) => e.wire == value, orElse: () => ContactEventType.other);
}

enum InteractionType {
  call('call'),
  meeting('meeting'),
  message('message'),
  note('note'),
  followUp('follow_up'),
  other('other');

  const InteractionType(this.wire);
  final String wire;

  static InteractionType fromWire(String? value) => InteractionType.values
      .firstWhere((e) => e.wire == value, orElse: () => InteractionType.note);
}

enum ContactEventSource {
  confirmed('confirmed'),
  estimated('estimated'),
  assumed('assumed');

  const ContactEventSource(this.wire);
  final String wire;

  static ContactEventSource fromWire(String? value) =>
      ContactEventSource.values.firstWhere((e) => e.wire == value,
          orElse: () => ContactEventSource.assumed);
}

List<String> _stringList(dynamic value) => stringIdList(value);

/// Calendar dates arrive as `YYYY-MM-DD`; timestamps are accepted too.
DateTime? _parseDate(dynamic value) {
  if (value == null) return null;
  final raw = value.toString().trim();
  if (raw.isEmpty) return null;
  final head = raw.length >= 10 ? raw.substring(0, 10) : raw;
  if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(head)) {
    final parts = head.split('-');
    return DateTime(
        int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
  }
  return parseApiDateTime(value);
}

/// Contact. Mirrors `ContactSerializer` (detail) and tolerates the raw
/// `ContactDTO` list shape (`owner_id`, `group_ids`, and `tag_ids` /
/// `category_id` when present, instead of `owner` / `tags` /
/// `category`). Note the current backend DTO carries no tags/category,
/// so list rows have empty [tags] until it does.
class Contact {
  const Contact({
    required this.id,
    this.ownerId = '',
    this.firstName = '',
    this.lastName = '',
    this.displayName = '',
    this.email = '',
    this.phone = '',
    this.address = '',
    this.birthday,
    this.timezone = 'UTC',
    this.relationshipType = RelationshipType.other,
    this.description = '',
    this.notes = '',
    this.isFavorite = false,
    this.isArchived = false,
    this.tags = const [],
    this.groupIds = const [],
    this.category,
    this.areaId,
    this.areaName,
    this.areaColor,
    this.tagIds = const [],
    this.rollup,
    this.archivedAt,
    this.createdAt,
    this.updatedAt,
    this.cadenceDays,
    this.lastTouch,
    this.nextDue,
    this.cadenceStatus,
    this.openPromise = '',
    this.context = '',
    this.amount,
    this.currencyCode,
  });

  final String id;
  final String ownerId;
  final String firstName;
  final String lastName;
  final String displayName;
  final String email;
  final String phone;
  final String address;
  final DateTime? birthday;
  final String timezone;
  final RelationshipType relationshipType;
  final String description;
  final String notes;
  final bool isFavorite;
  final bool isArchived;
  final List<String> tags;
  final List<String> groupIds;
  final String? category;
  final String? areaId;
  final String? areaName;
  final String? areaColor;
  final List<String> tagIds;
  final Rollup? rollup;

  /// Phase 2 cadence (46) + money attached to person (10).
  final int? cadenceDays;
  final DateTime? lastTouch;
  final DateTime? nextDue;
  final String? cadenceStatus;
  final String openPromise;
  final String context;
  final String? amount;
  final String? currencyCode;
  final DateTime? archivedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Display name with a fallback built from the name parts.
  String get name {
    if (displayName.trim().isNotEmpty) return displayName;
    return '$firstName $lastName'.trim();
  }

  factory Contact.fromJson(Map<String, dynamic> json) {
    final archivedAt = parseApiDateTime(json['archived_at']);
    final rawCategory = json['category'] ?? json['category_id'];
    final (areaId, areaName, areaColor) = areaFieldsFromJson(json);
    return Contact(
      id: (json['id'] ?? '').toString(),
      ownerId:
          stringOrNull(json['owner']) ?? stringOrNull(json['owner_id']) ?? '',
      firstName: (json['first_name'] ?? '').toString(),
      lastName: (json['last_name'] ?? '').toString(),
      displayName: (json['display_name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      birthday: _parseDate(json['birthday']),
      timezone: stringOrNull(json['timezone']) ?? 'UTC',
      relationshipType:
          RelationshipType.fromWire(json['relationship_type']?.toString()),
      description: (json['description'] ?? '').toString(),
      notes: (json['notes'] ?? '').toString(),
      isFavorite: boolOr(json['is_favorite']),
      isArchived: json['is_archived'] is bool
          ? json['is_archived'] as bool
          : archivedAt != null,
      tags: _stringList(json['tags'] ?? json['tag_ids']),
      groupIds: _stringList(json['group_ids'] ?? json['groups']),
      category: rawCategory is Map
          ? (stringOrNull(rawCategory['name']) ??
              stringOrNull(rawCategory['id']))
          : stringOrNull(rawCategory),
      areaId: areaId,
      areaName: areaName,
      areaColor: areaColor,
      tagIds: stringIdList(json['tag_ids'] ?? json['tags']),
      rollup: Rollup.fromJsonOrNull(json['rollup']),
      cadenceDays: intOrNull(json['cadence_days']),
      lastTouch:
          parseApiDateTime(json['last_touch'] ?? json['last_contact_at']),
      nextDue: parseApiDateTime(json['next_due'] ?? json['next_contact_due']),
      cadenceStatus: stringOrNull(json['cadence_status']),
      openPromise: (json['open_promise'] ?? '').toString(),
      context: (json['context'] ?? '').toString(),
      amount: json['amount']?.toString(),
      currencyCode: stringOrNull(json['currency_code'] ?? json['currency']),
      archivedAt: archivedAt,
      createdAt: parseApiDateTime(json['created_at']),
      updatedAt: parseApiDateTime(json['updated_at']),
    );
  }
}

/// Writable contact fields (`ContactCreateSerializer` / `ContactUpdateSerializer`).
/// Non-edited fields default to the existing values so updates never wipe them.
class ContactDraft {
  const ContactDraft({
    this.firstName = '',
    this.lastName = '',
    this.email = '',
    this.phone = '',
    this.address = '',
    this.birthday,
    this.timezone = 'UTC',
    this.relationshipType = RelationshipType.other,
    this.description = '',
    this.notes = '',
    this.isFavorite = false,
    this.areaId,
    this.tagIds = const [],
    this.cadenceDays,
  });

  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String address;
  final DateTime? birthday;
  final String timezone;
  final RelationshipType relationshipType;
  final String description;
  final String notes;
  final bool isFavorite;
  final String? areaId;
  final List<String> tagIds;
  final int? cadenceDays;

  Map<String, dynamic> toJson() => {
        'first_name': firstName.trim(),
        'last_name': lastName.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'address': address.trim(),
        if (birthday != null) 'birthday': formatApiDate(birthday!),
        'timezone': timezone.isEmpty ? 'UTC' : timezone,
        'relationship_type': relationshipType.wire,
        'description': description.trim(),
        'notes': notes.trim(),
        'is_favorite': isFavorite,
        'area_id': areaId,
        'tag_ids': tagIds,
        if (cadenceDays != null) 'cadence_days': cadenceDays,
      };
}

/// Contact group. List responses use `member_count`; service DTOs use `contact_count`.
class ContactGroup {
  const ContactGroup({
    required this.id,
    this.ownerId = '',
    this.name = '',
    this.description = '',
    this.color = '#6366f1',
    this.memberCount = 0,
    this.contacts = const [],
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String name;
  final String description;
  final String color;
  final int memberCount;
  final List<Contact> contacts;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory ContactGroup.fromJson(Map<String, dynamic> json) => ContactGroup(
        id: (json['id'] ?? '').toString(),
        ownerId:
            stringOrNull(json['owner']) ?? stringOrNull(json['owner_id']) ?? '',
        name: (json['name'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
        color: stringOrNull(json['color']) ?? '#6366f1',
        memberCount: intOrNull(json['member_count']) ??
            intOrNull(json['contact_count']) ??
            0,
        contacts: (json['contacts'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((e) => Contact.fromJson(Map<String, dynamic>.from(e)))
            .toList(growable: false),
        createdAt: parseApiDateTime(json['created_at']),
        updatedAt: parseApiDateTime(json['updated_at']),
      );
}

class ContactGroupDraft {
  const ContactGroupDraft(
      {this.name = '', this.description = '', this.color = '#6366f1'});

  final String name;
  final String description;
  final String color;

  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'description': description.trim(),
        'color': color,
      };
}

/// Contact event. List responses carry `contact`; DTOs may only carry `contact_id`.
class ContactEvent {
  const ContactEvent({
    required this.id,
    this.contactId = '',
    this.title = '',
    this.description = '',
    this.eventType = ContactEventType.other,
    this.start,
    this.end,
    this.timezone = 'UTC',
    this.allDay = false,
    this.location = '',
    this.source = ContactEventSource.assumed,
    this.lastConfirmed,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String contactId;
  final String title;
  final String description;
  final ContactEventType eventType;
  final DateTime? start;
  final DateTime? end;
  final String timezone;
  final bool allDay;
  final String location;
  final ContactEventSource source;
  final DateTime? lastConfirmed;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory ContactEvent.fromJson(Map<String, dynamic> json) => ContactEvent(
        id: (json['id'] ?? '').toString(),
        contactId: stringOrNull(json['contact']) ??
            stringOrNull(json['contact_id']) ??
            '',
        title: (json['title'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
        eventType: ContactEventType.fromWire(json['event_type']?.toString()),
        start: parseApiDateTime(json['start']),
        end: parseApiDateTime(json['end']),
        timezone: stringOrNull(json['timezone']) ?? 'UTC',
        allDay: boolOr(json['all_day']),
        location: (json['location'] ?? '').toString(),
        source: ContactEventSource.fromWire(json['source']?.toString()),
        lastConfirmed: parseApiDateTime(json['last_confirmed']),
        createdAt: parseApiDateTime(json['created_at']),
        updatedAt: parseApiDateTime(json['updated_at']),
      );
}

/// Writable event fields (`ContactEventCreateSerializer`).
class ContactEventDraft {
  const ContactEventDraft({
    required this.contactId,
    required this.start,
    required this.end,
    this.title = '',
    this.description = '',
    this.eventType = ContactEventType.other,
    this.timezone = 'UTC',
    this.allDay = false,
    this.location = '',
    this.source = ContactEventSource.assumed,
  });

  final String contactId;
  final DateTime start;
  final DateTime end;
  final String title;
  final String description;
  final ContactEventType eventType;
  final String timezone;
  final bool allDay;
  final String location;
  final ContactEventSource source;

  Map<String, dynamic> toJson() => {
        'contact': contactId,
        'title': title.trim(),
        'description': description.trim(),
        'event_type': eventType.wire,
        'start': formatApiDateTime(start),
        'end': formatApiDateTime(end),
        'timezone': timezone.isEmpty ? 'UTC' : timezone,
        'all_day': allDay,
        'location': location.trim(),
        'source': source.wire,
      };
}

/// Interaction history entry. `is_follow_up_due` is server-computed when
/// present, and otherwise derived from `follow_up_date` against today.
class Interaction {
  const Interaction({
    required this.id,
    this.contactId = '',
    this.interactionType = InteractionType.note,
    this.title = '',
    this.description = '',
    this.occurredAt,
    this.followUpDate,
    this.followUpNotes = '',
    this.isFollowUpDue = false,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String contactId;
  final InteractionType interactionType;
  final String title;
  final String description;
  final DateTime? occurredAt;
  final DateTime? followUpDate;
  final String followUpNotes;
  final bool isFollowUpDue;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Interaction.fromJson(Map<String, dynamic> json) {
    final followUpDate = _parseDate(json['follow_up_date']);
    final rawDue = json['is_follow_up_due'] ?? json['follow_up_due'];
    final bool due;
    if (rawDue != null) {
      due = boolOr(rawDue);
    } else if (followUpDate != null) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final date =
          DateTime(followUpDate.year, followUpDate.month, followUpDate.day);
      due = !date.isAfter(today);
    } else {
      due = false;
    }
    return Interaction(
      id: (json['id'] ?? '').toString(),
      contactId: stringOrNull(json['contact']) ??
          stringOrNull(json['contact_id']) ??
          '',
      interactionType:
          InteractionType.fromWire(json['interaction_type']?.toString()),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      occurredAt: parseApiDateTime(json['occurred_at']),
      followUpDate: followUpDate,
      followUpNotes: (json['follow_up_notes'] ?? '').toString(),
      isFollowUpDue: due,
      createdAt: parseApiDateTime(json['created_at']),
      updatedAt: parseApiDateTime(json['updated_at']),
    );
  }
}

/// Writable interaction fields (`InteractionCreateSerializer`).
class InteractionDraft {
  const InteractionDraft({
    required this.contactId,
    this.interactionType = InteractionType.note,
    this.title = '',
    this.description = '',
    this.occurredAt,
    this.followUpDate,
    this.followUpNotes = '',
  });

  final String contactId;
  final InteractionType interactionType;
  final String title;
  final String description;
  final DateTime? occurredAt;
  final DateTime? followUpDate;
  final String followUpNotes;

  Map<String, dynamic> toJson() => {
        'contact': contactId,
        'interaction_type': interactionType.wire,
        'title': title.trim(),
        'description': description.trim(),
        'occurred_at': formatApiDateTime(occurredAt),
        'follow_up_date':
            followUpDate == null ? null : formatApiDate(followUpDate!),
        'follow_up_notes': followUpNotes.trim(),
      };

  /// `InteractionUpdateSerializer` does not accept the contact link.
  Map<String, dynamic> toUpdateJson() =>
      Map<String, dynamic>.from(toJson())..remove('contact');
}

/// Weekly availability rule. `weekday` is 0=Monday .. 6=Sunday.
class AvailabilityRule {
  const AvailabilityRule({
    required this.id,
    this.contactId = '',
    this.weekday = 0,
    this.startTime = '',
    this.endTime = '',
    this.availabilityType = AvailabilityType.unknown,
    this.validFrom,
    this.validUntil,
    this.source = ContactEventSource.assumed,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String contactId;
  final int weekday;
  final String startTime;
  final String endTime;
  final AvailabilityType availabilityType;
  final DateTime? validFrom;
  final DateTime? validUntil;
  final ContactEventSource source;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory AvailabilityRule.fromJson(Map<String, dynamic> json) =>
      AvailabilityRule(
        id: (json['id'] ?? '').toString(),
        contactId: stringOrNull(json['contact']) ??
            stringOrNull(json['contact_id']) ??
            '',
        weekday: intOrNull(json['weekday']) ?? 0,
        startTime: stringOrNull(json['start_time']) ?? '',
        endTime: stringOrNull(json['end_time']) ?? '',
        availabilityType:
            AvailabilityType.fromWire(json['availability_type']?.toString()),
        validFrom: _parseDate(json['valid_from']),
        validUntil: _parseDate(json['valid_until']),
        source: ContactEventSource.fromWire(json['source']?.toString()),
        createdAt: parseApiDateTime(json['created_at']),
        updatedAt: parseApiDateTime(json['updated_at']),
      );
}

/// Writable availability fields (`AvailabilityRuleSerializer` via the view).
class AvailabilityRuleDraft {
  const AvailabilityRuleDraft({
    required this.contactId,
    required this.weekday,
    required this.startTime,
    required this.endTime,
    this.availabilityType = AvailabilityType.free,
    this.validFrom,
    this.validUntil,
    this.source = ContactEventSource.assumed,
  });

  final String contactId;
  final int weekday;
  final String startTime;
  final String endTime;
  final AvailabilityType availabilityType;
  final DateTime? validFrom;
  final DateTime? validUntil;
  final ContactEventSource source;

  Map<String, dynamic> toJson() => {
        'contact': contactId,
        'weekday': weekday,
        'start_time': startTime,
        'end_time': endTime,
        'availability_type': availabilityType.wire,
        if (validFrom != null) 'valid_from': formatApiDate(validFrom!),
        if (validUntil != null) 'valid_until': formatApiDate(validUntil!),
        'source': source.wire,
      };
}
