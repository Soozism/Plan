import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show TextEditingController, TextSelection;
import 'package:personal_os/core/utils/jalali.dart';
import 'package:personal_os/features/finance/domain/finance.dart';
import 'package:personal_os/features/notes/domain/note.dart';
import 'package:personal_os/features/planner/domain/calendar_event.dart';
import 'package:personal_os/features/planner/domain/planner_task.dart';
import 'package:personal_os/features/projects/domain/project.dart';
import 'package:personal_os/features/relations/domain/relations.dart';
import 'package:personal_os/features/relations/presentation/entity_picker.dart';

void main() {
  group('links parsing', () {
    test('outgoing/incoming envelope with titles', () {
      final bundle = LinksBundle.fromJson(
        {
          'outgoing': [
            {
              'id': 'l1',
              'relation_type': 'serves',
              'source_type': 'task',
              'source_id': 't1',
              'source_title': 'Send CV',
              'target_type': 'goal',
              'target_id': 'g1',
              'target_title': 'Germany',
              'created_at': '2026-12-23T10:00:00Z',
            },
          ],
          'incoming': [
            {
              'id': 'l2',
              'relation_type': 'mentions',
              'source_type': 'note',
              'source_id': 'n1',
              'source_title': 'Meeting',
              'target_type': 'task',
              'target_id': 't1',
              'target_title': 'Send CV',
            },
          ],
        },
        type: 'task',
        id: 't1',
      );
      expect(bundle.outgoing.single.relationType, RelationType.serves);
      expect(bundle.outgoing.single.otherEnd('task', 't1').title, 'Germany');
      expect(bundle.incoming.single.otherEnd('task', 't1').type, 'note');
    });

    test('bare list splits by direction; unknown relation falls back', () {
      final bundle = LinksBundle.fromJson(
        [
          {
            'id': 7,
            'relation_type': 'whatever',
            'source_type': 'people',
            'source_id': 'c1',
            'target_type': 'project',
            'target_id': 'p1',
          },
        ],
        type: 'project',
        id: 'p1',
      );
      expect(bundle.incoming.single.id, '7');
      expect(bundle.incoming.single.sourceType, 'contact');
      expect(bundle.incoming.single.relationType, RelationType.related);
    });

    test('paged envelope rows', () {
      final rows = asJsonRows({
        'items': [
          {'type': 'goal', 'id': 'g1', 'title': 'Germany'},
        ],
        'total': 1,
      });
      expect(rows.single['title'], 'Germany');
      expect(asJsonRows(null), isEmpty);
      expect(asJsonRows('junk'), isEmpty);
    });
  });

  group('backlinks + activity', () {
    test('parse snippet and verb', () {
      final backlink = Backlink.fromJson({
        'source_type': 'note',
        'source_id': 'n1',
        'source_title': 'Meeting notes',
        'snippet': '…send [[CV]] to…',
      });
      expect(backlink.snippet, contains('[[CV]]'));

      final item = ActivityItem.fromJson({
        'id': 'a1',
        'verb': 'task_completed',
        'entity_type': 'task',
        'entity_id': 't1',
        'title': 'Send CV',
        'detail': 'done',
        'created_at': '2026-12-23T10:00:00Z',
      });
      expect(item.verb, 'task_completed');
      expect(item.entity.key, 'task:t1');
    });
  });

  group('area + tags', () {
    test('counts from object and flat fields', () {
      final area = Area.fromJson({
        'id': 'a1',
        'name': 'Migration',
        'color': '#2F6F62',
        'sort_order': 2,
        'archived': false,
        'counts': {'projects': 2, 'goals': 1},
        'task_count': 5,
      });
      expect(area.counts['project'], 2);
      expect(area.counts['goal'], 1);
      expect(area.counts['task'], 5);
      expect(area.totalCount, 8);
      expect(area.toJson()['color'], '#2F6F62');
    });

    test('embedded area fields in entity payloads', () {
      expect(
        areaFieldsFromJson({
          'area': {'id': 'a1', 'name': 'Work', 'color': '#123456'},
        }),
        ('a1', 'Work', '#123456'),
      );
      expect(areaFieldsFromJson({'area_id': 'a2'}), ('a2', null, null));
      expect(areaFieldsFromJson({}), (null, null, null));
    });
  });

  group('rollup', () {
    test('combined fractions from counts, money stays string', () {
      final rollup = Rollup.fromJsonOrNull({
        'tasks_total': 10,
        'tasks_done': 4,
        'tasks_in_progress': 2,
        'nodes_total': 5,
        'nodes_done': 1,
        'milestones_total': 5,
        'milestones_done': 5,
        'hours_logged': 12.5,
        'spent': '1500000',
        'budget': '3000000',
        'currency': 'IRR',
        'next_deadline': '2027-01-15T00:00:00Z',
      })!;
      expect(rollup.doneFraction, closeTo(0.5, 0.001));
      expect(rollup.inProgressFraction, closeTo(0.1, 0.001));
      expect(rollup.spentAmount, '1500000');
      expect(rollup.nextDeadline, isNotNull);
    });

    test('absent or empty rollup is null; percent fallback', () {
      expect(Rollup.fromJsonOrNull(null), isNull);
      expect(Rollup.fromJsonOrNull({}), isNull);
      final rollup = Rollup.fromJsonOrNull({'progress_percent': 40})!;
      expect(rollup.doneFraction, closeTo(0.4, 0.001));
      final contact = Rollup.fromJsonOrNull({
        'last_contact_at': '2026-12-20T00:00:00Z',
        'open_promises': 2,
      })!;
      expect(contact.openPromises, 2);
    });

    test('project payload embeds area, tags and rollup tolerantly', () {
      final project = Project.fromJson({
        'id': 'p1',
        'title': 'Migration',
        'area_id': 'a1',
        'tag_ids': ['t1', 't2'],
        'rollup': {'tasks_total': 3, 'tasks_done': 1},
      });
      expect(project.areaId, 'a1');
      expect(project.tagIds, ['t1', 't2']);
      expect(project.rollup?.tasksDone, 1);

      final bare = Project.fromJson({'id': 'p2', 'title': 'Bare'});
      expect(bare.areaId, isNull);
      expect(bare.rollup, isNull);
    });
  });

  group('project overview', () {
    test('sections and money parse; missing sections are empty', () {
      final overview = ProjectOverview.fromJson({
        'tasks': [
          {
            'id': 't1',
            'title': 'Send CV',
            'status': 'todo',
            'due_date': '2027-01-01',
          },
        ],
        'people': [
          {'id': 'c1', 'display_name': 'Referrer'},
        ],
        'money': {'spent': '500000', 'budget': '1000000', 'currency': 'IRR'},
        'attachments': [
          {'id': 'f1', 'filename': 'cv.pdf', 'size': 2048},
        ],
        'rollup': {'progress_percent': 25},
      });
      expect(overview.tasks.single.type, 'task');
      expect(overview.people.single.title, 'Referrer');
      expect(overview.goals, isEmpty);
      expect(overview.moneySpent, '500000');
      expect(overview.attachments.single.name, 'cv.pdf');
      expect(ProjectOverview.fromJson(null).isEmpty, isTrue);
    });
  });

  group('drafts carry relations', () {
    test('task draft selectors', () {
      const draft = TaskDraft(
        title: 'Send CV',
        projectId: 'p1',
        projectNodeId: 'n1',
        goalId: 'g1',
        contactIds: ['c1'],
        tagIds: ['t1'],
      );
      final json = draft.toJson();
      expect(json['project'], 'p1');
      expect(json['project_node'], 'n1');
      expect(json['goal'], 'g1');
      expect(json['contact_ids'], ['c1']);
      expect(json['tag_ids'], ['t1']);
    });

    test('event, transaction and note drafts', () {
      final event = const CalendarEventDraft(
        title: 'Call',
        contactIds: ['c1'],
        taskId: 't1',
        habitId: 'h1',
      ).toJson();
      expect(event['contacts'], ['c1']);
      expect(event['task'], 't1');
      expect(event['habit'], 'h1');

      final tx = TransactionDraft(
        type: FinanceTransactionType.expense,
        accountId: 'a1',
        amount: '500000',
        date: DateTime(2026, 12, 23),
        projectId: 'p1',
        goalId: 'g1',
        contactId: 'c1',
      ).toJson();
      expect(tx['project_id'], 'p1');
      expect(tx['goal_id'], 'g1');
      expect(tx['contact_id'], 'c1');

      final note = const NoteDraft(
        title: 'N',
        body: '[[Germany]]',
        areaId: 'a1',
        tagIds: ['t1'],
      ).toJson();
      expect(note['area_id'], 'a1');
      expect(note['tag_ids'], ['t1']);
    });
  });

  group('mention + jalali', () {
    test('insertMentionAtCursor inserts [[Title]] at selection', () {
      final controller = TextEditingController(text: 'Send to ');
      controller.selection = const TextSelection.collapsed(offset: 8);
      insertMentionAtCursor(controller, 'Germany goal');
      expect(controller.text, 'Send to [[Germany goal]]');
      expect(controller.selection.start, controller.text.length);
    });

    test('Jalali date renders in English locale too', () {
      // 2026-12-23 Gregorian = 2 Dey 1405. Livefix Jalali-everywhere:
      // Persian month names in both locales, digits follow the locale.
      expect(formatAppDate(DateTime(2026, 12, 23), 'en'), '2 دی 1405');
      expect(formatAppDate(DateTime(2026, 12, 23), 'fa'), '۲ دی ۱۴۰۵');
    });

    test('entity routes', () {
      expect(EntityTypes.routeFor('project', 'p1'), '/projects/p1');
      expect(EntityTypes.routeFor('contact', 'c1'), '/people/c1');
      expect(EntityTypes.routeFor('note', 'n1'), '/notes/n1');
      expect(EntityTypes.routeFor('area', 'a1'), '/areas/a1');
      expect(EntityTypes.normalize('people'), 'contact');
    });
  });
}
