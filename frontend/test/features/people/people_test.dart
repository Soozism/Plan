import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/features/people/domain/contact.dart';

void main() {
  group('Contact', () {
    test('fromJson parses ContactSerializer payload with nulls', () {
      final contact = Contact.fromJson({
        'id': 'c-1',
        'owner': 'u-1',
        'first_name': 'Ada',
        'last_name': 'Lovelace',
        'display_name': '',
        'email': 'ada@example.com',
        'phone': null,
        'address': '',
        'birthday': '1815-12-10',
        'timezone': 'Europe/London',
        'relationship_type': 'colleague',
        'description': 'Analytical engine',
        'notes': null,
        'is_favorite': true,
        'is_archived': false,
        'tags': ['math', 'history'],
        'category': {'id': 'cat-1', 'name': 'Work'},
        'archived_at': null,
        'created_at': '2026-12-18T09:00:00Z',
        'updated_at': '2026-12-19T10:30:00Z',
      });

      expect(contact.id, 'c-1');
      expect(contact.ownerId, 'u-1');
      expect(contact.name, 'Ada Lovelace');
      expect(contact.email, 'ada@example.com');
      expect(contact.phone, '');
      expect(contact.birthday, DateTime(1815, 12, 10));
      expect(contact.timezone, 'Europe/London');
      expect(contact.relationshipType, RelationshipType.colleague);
      expect(contact.notes, '');
      expect(contact.isFavorite, isTrue);
      expect(contact.isArchived, isFalse);
      expect(contact.tags, ['math', 'history']);
      expect(contact.category, 'Work');
      expect(contact.archivedAt, isNull);
      expect(contact.createdAt?.toUtc(), DateTime.utc(2026, 12, 18, 9));
      expect(contact.updatedAt?.toUtc(), DateTime.utc(2026, 12, 19, 10, 30));
    });

    test('fromJson tolerates missing fields and derives archive state', () {
      final contact = Contact.fromJson({
        'display_name': 'Grace',
        'relationship_type': 'unknown_kind',
        'is_archived': null,
        'archived_at': '2026-12-01T00:00:00Z',
        'category': 'Friends',
      });

      expect(contact.id, '');
      expect(contact.name, 'Grace');
      expect(contact.relationshipType, RelationshipType.other);
      expect(contact.timezone, 'UTC');
      expect(contact.isArchived, isTrue);
      expect(contact.isFavorite, isFalse);
      expect(contact.category, 'Friends');
      expect(contact.birthday, isNull);
    });

    test('fromJson parses the raw ContactDTO list shape', () {
      final contact = Contact.fromJson({
        'id': 'c-2',
        'owner_id': 'u-1',
        'first_name': 'Grace',
        'last_name': 'Hopper',
        'display_name': 'Grace Hopper',
        'email': 'grace@example.com',
        'phone': '',
        'address': '',
        'birthday': null,
        'timezone': 'UTC',
        'relationship_type': 'colleague',
        'description': '',
        'notes': '',
        'is_favorite': false,
        'is_archived': false,
        'group_ids': ['grp-1', 'grp-2'],
        'tag_ids': ['tag-1'],
        'category_id': 'cat-1',
        'archived_at': null,
        'created_at': '2026-12-18T09:00:00Z',
        'updated_at': '2026-12-18T09:00:00Z',
      });

      expect(contact.ownerId, 'u-1');
      expect(contact.groupIds, ['grp-1', 'grp-2']);
      expect(contact.tags, ['tag-1']);
      expect(contact.category, 'cat-1');
    });

    test('ContactDraft.toJson trims input and keeps update fields', () {
      final draft = ContactDraft(
        firstName: ' Ada ',
        lastName: ' Lovelace ',
        email: ' ada@example.com ',
        phone: ' 555 ',
        birthday: DateTime(1815, 12, 10),
        timezone: '',
        relationshipType: RelationshipType.friend,
        notes: ' note ',
        isFavorite: true,
      ).toJson();

      expect(draft['first_name'], 'Ada');
      expect(draft['last_name'], 'Lovelace');
      expect(draft['email'], 'ada@example.com');
      expect(draft['phone'], '555');
      expect(draft['birthday'], '1815-12-10');
      expect(draft['timezone'], 'UTC');
      expect(draft['relationship_type'], 'friend');
      expect(draft['description'], '');
      expect(draft['address'], '');
      expect(draft['notes'], 'note');
      expect(draft['is_favorite'], isTrue);
    });

    test('ContactDraft.toJson omits an unset birthday', () {
      final draft = const ContactDraft(firstName: 'A', lastName: 'B').toJson();
      expect(draft.containsKey('birthday'), isFalse);
      expect(draft['relationship_type'], 'other');
      expect(draft['timezone'], 'UTC');
    });
  });

  group('ContactGroup', () {
    test('fromJson parses member_count and nested contacts', () {
      final group = ContactGroup.fromJson({
        'id': 'g-1',
        'owner': 'u-1',
        'name': 'Family',
        'description': 'Close family',
        'color': null,
        'member_count': 2,
        'contacts': [
          {'id': 'c-1', 'first_name': 'Ada', 'last_name': 'Lovelace'},
          {'id': 'c-2', 'first_name': 'Grace', 'last_name': 'Hopper'},
        ],
        'created_at': '2026-12-18T09:00:00Z',
      });

      expect(group.memberCount, 2);
      expect(group.color, '#6366f1');
      expect(group.contacts.map((c) => c.name), ['Ada Lovelace', 'Grace Hopper']);
    });

    test('fromJson accepts contact_count fallback and absent contacts', () {
      final group = ContactGroup.fromJson({'id': 'g-2', 'name': 'Work', 'contact_count': 3});
      expect(group.memberCount, 3);
      expect(group.contacts, isEmpty);
      expect(group.ownerId, '');
    });

    test('ContactGroupDraft.toJson sends trimmed editable fields', () {
      final json = const ContactGroupDraft(
        name: ' Friends ',
        description: ' People ',
        color: '#ff0000',
      ).toJson();
      expect(json, {'name': 'Friends', 'description': 'People', 'color': '#ff0000'});
    });
  });

  group('ContactEvent', () {
    test('fromJson parses event payload and tolerates contact_id', () {
      final event = ContactEvent.fromJson({
        'id': 'e-1',
        'contact_id': 'c-1',
        'title': 'Coffee',
        'description': null,
        'event_type': 'work_schedule',
        'start': '2026-12-20T09:00:00Z',
        'end': '2026-12-20T10:00:00Z',
        'timezone': 'UTC',
        'all_day': false,
        'location': 'Cafe',
        'source': 'confirmed',
        'last_confirmed': '2026-12-19T08:00:00Z',
      });

      expect(event.contactId, 'c-1');
      expect(event.title, 'Coffee');
      expect(event.description, '');
      expect(event.eventType, ContactEventType.workSchedule);
      expect(event.start?.toUtc(), DateTime.utc(2026, 12, 20, 9));
      expect(event.end?.toUtc(), DateTime.utc(2026, 12, 20, 10));
      expect(event.location, 'Cafe');
      expect(event.source, ContactEventSource.confirmed);
      expect(event.lastConfirmed?.toUtc(), DateTime.utc(2026, 12, 19, 8));
    });

    test('fromJson falls back on unknown enums and missing times', () {
      final event = ContactEvent.fromJson({'event_type': 'party', 'source': 'guess'});
      expect(event.id, '');
      expect(event.eventType, ContactEventType.other);
      expect(event.source, ContactEventSource.assumed);
      expect(event.start, isNull);
      expect(event.end, isNull);
      expect(event.allDay, isFalse);
      expect(event.timezone, 'UTC');
    });

    test('ContactEventDraft.toJson emits wire names and ISO timestamps', () {
      final start = DateTime.utc(2026, 12, 20, 9);
      final end = DateTime.utc(2026, 12, 20, 10);
      final json = ContactEventDraft(
        contactId: 'c-1',
        title: ' Coffee ',
        description: ' Chat ',
        eventType: ContactEventType.appointment,
        start: start,
        end: end,
        allDay: true,
        location: ' Cafe ',
        source: ContactEventSource.estimated,
      ).toJson();

      expect(json['contact'], 'c-1');
      expect(json['title'], 'Coffee');
      expect(json['description'], 'Chat');
      expect(json['event_type'], 'appointment');
      expect(DateTime.parse(json['start'] as String).toUtc(), start);
      expect(DateTime.parse(json['end'] as String).toUtc(), end);
      expect(json['all_day'], isTrue);
      expect(json['location'], 'Cafe');
      expect(json['source'], 'estimated');
      expect(json['timezone'], 'UTC');
    });
  });

  group('Interaction', () {
    test('fromJson uses server is_follow_up_due and parses fields', () {
      final interaction = Interaction.fromJson({
        'id': 'i-1',
        'contact': 'c-1',
        'interaction_type': 'follow_up',
        'title': 'Call back',
        'description': 'About pricing',
        'occurred_at': '2026-12-18T15:00:00Z',
        'follow_up_date': '2999-01-01',
        'follow_up_notes': 'Bring quote',
        'is_follow_up_due': true,
        'created_at': '2026-12-18T15:01:00Z',
      });

      expect(interaction.contactId, 'c-1');
      expect(interaction.interactionType, InteractionType.followUp);
      expect(interaction.title, 'Call back');
      expect(interaction.occurredAt?.toUtc(), DateTime.utc(2026, 12, 18, 15));
      expect(interaction.followUpDate, DateTime(2999, 1, 1));
      expect(interaction.followUpNotes, 'Bring quote');
      expect(interaction.isFollowUpDue, isTrue);
    });

    test('fromJson derives due state when is_follow_up_due is absent', () {
      final past = Interaction.fromJson({
        'id': 'i-2',
        'interaction_type': 'call',
        'follow_up_date': '2020-01-15',
      });
      final future = Interaction.fromJson({
        'id': 'i-3',
        'interaction_type': 'weird',
        'follow_up_date': '2999-01-15',
        'follow_up_due': false,
      });
      final none = Interaction.fromJson({'id': 'i-4', 'follow_up_date': null});

      expect(past.isFollowUpDue, isTrue);
      expect(future.isFollowUpDue, isFalse);
      expect(future.interactionType, InteractionType.note);
      expect(none.isFollowUpDue, isFalse);
      expect(none.contactId, '');
      expect(none.occurredAt, isNull);
    });

    test('InteractionDraft wire formats and strips contact for updates', () {
      final draft = InteractionDraft(
        contactId: 'c-1',
        interactionType: InteractionType.meeting,
        title: ' Lunch ',
        description: ' Catch up ',
        occurredAt: DateTime.utc(2026, 12, 18, 12),
        followUpDate: DateTime(2026, 12, 25),
        followUpNotes: ' Send notes ',
      );
      final create = draft.toJson();
      expect(create['contact'], 'c-1');
      expect(create['interaction_type'], 'meeting');
      expect(create['title'], 'Lunch');
      expect(create['description'], 'Catch up');
      expect(DateTime.parse(create['occurred_at'] as String).toUtc(), DateTime.utc(2026, 12, 18, 12));
      expect(create['follow_up_date'], '2026-12-25');
      expect(create['follow_up_notes'], 'Send notes');

      final update = draft.toUpdateJson();
      expect(update.containsKey('contact'), isFalse);
      expect(update['interaction_type'], 'meeting');
      expect(update['follow_up_date'], '2026-12-25');

      final empty = const InteractionDraft(contactId: 'c-1').toJson();
      expect(empty['occurred_at'], isNull);
      expect(empty['follow_up_date'], isNull);
    });
  });

  group('AvailabilityRule', () {
    test('fromJson parses weekly rule payload', () {
      final rule = AvailabilityRule.fromJson({
        'id': 'r-1',
        'contact': 'c-1',
        'weekday': 4,
        'start_time': '09:00',
        'end_time': '17:30',
        'availability_type': 'busy',
        'valid_from': '2026-01-01',
        'valid_until': '2026-12-31',
        'source': 'confirmed',
      });

      expect(rule.id, 'r-1');
      expect(rule.contactId, 'c-1');
      expect(rule.weekday, 4);
      expect(rule.startTime, '09:00');
      expect(rule.endTime, '17:30');
      expect(rule.availabilityType, AvailabilityType.busy);
      expect(rule.validFrom, DateTime(2026, 1, 1));
      expect(rule.validUntil, DateTime(2026, 12, 31));
      expect(rule.source, ContactEventSource.confirmed);
    });

    test('fromJson falls back on unknown enum and missing values', () {
      final rule = AvailabilityRule.fromJson({'availability_type': 'maybe', 'source': 'guess'});
      expect(rule.id, '');
      expect(rule.contactId, '');
      expect(rule.weekday, 0);
      expect(rule.startTime, '');
      expect(rule.endTime, '');
      expect(rule.availabilityType, AvailabilityType.unknown);
      expect(rule.source, ContactEventSource.assumed);
      expect(rule.validFrom, isNull);
    });

    test('AvailabilityRuleDraft.toJson formats HH:mm and optional valid dates', () {
      final base = AvailabilityRuleDraft(
        contactId: 'c-1',
        weekday: 2,
        startTime: '08:00',
        endTime: '12:00',
      );
      final json = base.toJson();
      expect(json, {
        'contact': 'c-1',
        'weekday': 2,
        'start_time': '08:00',
        'end_time': '12:00',
        'availability_type': 'free',
        'source': 'assumed',
      });

      final dated = AvailabilityRuleDraft(
        contactId: 'c-1',
        weekday: 6,
        startTime: '10:00',
        endTime: '11:00',
        availabilityType: AvailabilityType.busy,
        validFrom: DateTime(2026, 2, 1),
        validUntil: DateTime(2026, 3, 1),
        source: ContactEventSource.estimated,
      ).toJson();
      expect(dated['availability_type'], 'busy');
      expect(dated['valid_from'], '2026-02-01');
      expect(dated['valid_until'], '2026-03-01');
      expect(dated['source'], 'estimated');
    });
  });
}
