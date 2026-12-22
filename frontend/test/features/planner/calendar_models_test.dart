import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/features/planner/domain/calendar_event.dart';
import 'package:personal_os/features/planner/domain/time_block.dart';

void main() {
  group('CalendarEvent.fromJson', () {
    test('parses realistic backend json', () {
      final e = CalendarEvent.fromJson({
        'id': 'ev1',
        'title': 'Standup',
        'description': 'daily',
        'event_type': 'meeting',
        'start': '2026-04-01T09:00:00Z',
        'end': '2026-04-01T09:30:00Z',
        'timezone': 'UTC',
        'all_day': false,
        'location': 'Room A',
        'contacts': ['c1', 'c2'],
        'status': 'confirmed',
        'recurrence_rule': null,
        'recurrence_exceptions': [],
        'reminder_minutes': [10, 30],
        'task': 't1',
        'task_title': 'Prep',
        'habit': null,
        'habit_title': null,
        'duration': '00:30:00',
        'created_at': '2026-03-01T00:00:00Z',
        'updated_at': '2026-03-02T00:00:00Z',
      });
      expect(e.id, 'ev1');
      expect(e.eventType, CalendarEventType.meeting);
      expect(e.status, CalendarEventStatus.confirmed);
      expect(e.contactIds, ['c1', 'c2']);
      expect(e.reminderMinutes, [10, 30]);
      expect(e.taskId, 't1');
      expect(e.durationMinutes, 30);
      expect(e.start, isNotNull);
      expect(e.end, isNotNull);
    });

    test('parses the raw CalendarEventDTO list shape', () {
      final e = CalendarEvent.fromJson({
        'id': 'ev2',
        'owner_id': 'u-1',
        'title': 'DTO event',
        'description': '',
        'event_type': 'meeting',
        'start': '2026-04-01T09:00:00Z',
        'end': '2026-04-01T10:30:00Z',
        'timezone': 'UTC',
        'all_day': false,
        'location': '',
        'contact_ids': ['c1', 'c2'],
        'status': 'confirmed',
        'recurrence_rule': null,
        'recurrence_exceptions': [],
        'reminder_minutes': [15],
        'task_id': 't1',
        'habit_id': 'h1',
        'task_title': 'Prep',
        'created_at': '2026-03-01T00:00:00Z',
        'updated_at': '2026-03-02T00:00:00Z',
      });
      expect(e.contactIds, ['c1', 'c2']);
      expect(e.taskId, 't1');
      expect(e.habitId, 'h1');
      expect(e.habitTitle, isNull);
      // No duration key in the DTO shape: derived from start/end.
      expect(e.durationMinutes, 90);
    });

    test('tolerates nulls and unknown enums', () {
      final e = CalendarEvent.fromJson({
        'id': 5,
        'title': null,
        'event_type': 'weird',
        'status': 'nope',
        'contacts': null,
        'reminder_minutes': [null, '5', 15],
        'recurrence_exceptions': null,
      });
      expect(e.id, '5');
      expect(e.title, '');
      expect(e.eventType, CalendarEventType.other);
      expect(e.status, CalendarEventStatus.confirmed);
      expect(e.contactIds, isEmpty);
      expect(e.reminderMinutes, [5, 15]);
      expect(e.start, isNull);
      expect(e.durationMinutes, isNull);
    });
  });

  group('CalendarEventDraft.toJson', () {
    test('serializes wire format', () {
      final json = CalendarEventDraft(
        title: '  Demo  ',
        description: 'd',
        eventType: CalendarEventType.work,
        start: DateTime.utc(2026, 4, 1, 8, 0, 0),
        end: DateTime.utc(2026, 4, 1, 9, 0, 0),
        allDay: true,
        location: ' L ',
        reminderMinutes: const [15],
        taskId: 't9',
      ).toJson();
      expect(json['title'], 'Demo');
      expect(json['event_type'], 'work');
      expect(json['start'], '2026-04-01T08:00:00Z');
      expect(json['end'], '2026-04-01T09:00:00Z');
      expect(json['all_day'], true);
      expect(json['location'], 'L');
      expect(json['reminder_minutes'], [15]);
      expect(json['task'], 't9');
    });
  });

  group('TimeBlock', () {
    test('parses realistic backend json', () {
      final b = TimeBlock.fromJson({
        'id': 'b1',
        'task': 't1',
        'task_title': 'Deep work',
        'start': '2026-04-01T10:00:00Z',
        'end': '2026-04-01T11:30:00Z',
        'timezone': 'UTC',
        'is_completed': false,
        'is_cancelled': false,
        'duration': '01:30:00',
        'created_at': '2026-03-01T00:00:00Z',
        'updated_at': '2026-03-02T00:00:00Z',
      });
      expect(b.id, 'b1');
      expect(b.taskId, 't1');
      expect(b.taskTitle, 'Deep work');
      expect(b.durationMinutes, 90);
      expect(b.isActive, true);
    });

    test('tolerates nulls', () {
      final b = TimeBlock.fromJson({'id': 'b2'});
      expect(b.taskId, isNull);
      expect(b.start, isNull);
      expect(b.isCompleted, false);
      expect(b.isCancelled, false);
      expect(b.durationMinutes, isNull);
      expect(b.isActive, true);
    });

    test('draft serializes create/update shapes', () {
      final draft = TimeBlockDraft(
        taskId: 't1',
        start: DateTime.utc(2026, 4, 1, 10),
        end: DateTime.utc(2026, 4, 1, 11),
        isCompleted: true,
      );
      final create = draft.toCreateJson();
      final update = draft.toUpdateJson();
      expect(create['task_id'], 't1');
      expect(create['start'], '2026-04-01T10:00:00Z');
      expect(create.containsKey('is_completed'), false);
      expect(update['is_completed'], true);
      expect(update['is_cancelled'], false);
    });
  });
}
