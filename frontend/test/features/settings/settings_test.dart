import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/features/auth/domain/app_user.dart';
import 'package:personal_os/features/settings/domain/user_settings.dart';

void main() {
  group('UserSettings', () {
    test('fromJson parses a realistic UserSettingsSerializer payload', () {
      final settings = UserSettings.fromJson({
        'timezone': 'Asia/Tehran',
        'locale': 'fa-IR',
        'week_start_day': 6,
        'date_format': 'YYYY/MM/DD',
        'time_format': 'HH:mm:ss',
        'datetime_format': 'YYYY/MM/DD HH:mm',
        'default_currency': 'IRR',
        'email_notifications': false,
        'push_notifications': false,
        'task_reminders': true,
        'deadline_reminders': false,
        'calendar_reminders': true,
        'budget_alerts': false,
        'goal_reminders': true,
        'habit_reminders': false,
        'ai_approval_requests': false,
        'default_task_duration': 45,
        'show_completed_tasks': false,
        'auto_archive_completed': true,
        'auto_archive_days': 14,
        'ai_enabled': false,
        'ai_model': 'gpt-4.1-mini',
        'ai_temperature': '1.25',
        'ai_max_tokens': 8000,
        'ai_auto_execute_read': false,
        'ai_auto_execute_controlled': true,
        'ai_require_approval_sensitive': false,
        'analytics_enabled': false,
        'crash_reporting': false,
        'data_sharing': true,
      });

      expect(settings.timezone, 'Asia/Tehran');
      expect(settings.locale, 'fa-IR');
      expect(settings.weekStartDay, 6);
      expect(settings.dateFormat, 'YYYY/MM/DD');
      expect(settings.timeFormat, 'HH:mm:ss');
      expect(settings.datetimeFormat, 'YYYY/MM/DD HH:mm');
      expect(settings.defaultCurrency, 'IRR');
      expect(settings.emailNotifications, isFalse);
      expect(settings.pushNotifications, isFalse);
      expect(settings.taskReminders, isTrue);
      expect(settings.deadlineReminders, isFalse);
      expect(settings.calendarReminders, isTrue);
      expect(settings.budgetAlerts, isFalse);
      expect(settings.goalReminders, isTrue);
      expect(settings.habitReminders, isFalse);
      expect(settings.aiApprovalRequests, isFalse);
      expect(settings.defaultTaskDuration, 45);
      expect(settings.showCompletedTasks, isFalse);
      expect(settings.autoArchiveCompleted, isTrue);
      expect(settings.autoArchiveDays, 14);
      expect(settings.aiEnabled, isFalse);
      expect(settings.aiModel, 'gpt-4.1-mini');
      expect(settings.aiTemperature, 1.25);
      expect(settings.aiMaxTokens, 8000);
      expect(settings.aiAutoExecuteRead, isFalse);
      expect(settings.aiAutoExecuteControlled, isTrue);
      expect(settings.aiRequireApprovalSensitive, isFalse);
      expect(settings.analyticsEnabled, isFalse);
      expect(settings.crashReporting, isFalse);
      expect(settings.dataSharing, isTrue);
    });

    test('fromJson tolerates nulls and missing keys with model defaults', () {
      final settings = UserSettings.fromJson({
        'timezone': null,
        'locale': '',
        'week_start_day': null,
        'default_currency': null,
        'email_notifications': null,
        'auto_archive_completed': null,
        'ai_temperature': null,
        'ai_max_tokens': null,
        'data_sharing': null,
      });

      expect(settings.timezone, 'UTC');
      expect(settings.locale, 'en-US');
      expect(settings.weekStartDay, 0);
      expect(settings.dateFormat, 'YYYY-MM-DD');
      expect(settings.defaultCurrency, 'USD');
      expect(settings.emailNotifications, isTrue);
      expect(settings.autoArchiveCompleted, isFalse);
      expect(settings.autoArchiveDays, 30);
      expect(settings.aiModel, 'gpt-4o');
      expect(settings.aiTemperature, 0.7);
      expect(settings.aiMaxTokens, 4000);
      expect(settings.dataSharing, isFalse);
    });

    test('toPatchJson exposes exactly the writable wire fields', () {
      final patch = const UserSettings().toPatchJson();

      expect(patch.keys.toSet(), {
        'timezone',
        'locale',
        'week_start_day',
        'date_format',
        'time_format',
        'datetime_format',
        'default_currency',
        'email_notifications',
        'push_notifications',
        'task_reminders',
        'deadline_reminders',
        'calendar_reminders',
        'budget_alerts',
        'goal_reminders',
        'habit_reminders',
        'ai_approval_requests',
        'default_task_duration',
        'show_completed_tasks',
        'auto_archive_completed',
        'auto_archive_days',
        'ai_enabled',
        'ai_model',
        'ai_temperature',
        'ai_max_tokens',
        'ai_auto_execute_read',
        'ai_auto_execute_controlled',
        'ai_require_approval_sensitive',
        'analytics_enabled',
        'crash_reporting',
        'data_sharing',
      });
      expect(patch['ai_temperature'], isA<double>());
      expect(patch['default_task_duration'], 60);
      expect(patch['data_sharing'], isFalse);
    });

    test('diffFrom returns only values that differ from the loaded settings', () {
      const base = UserSettings();
      final draft = base.toPatchJson()
        ..['timezone'] = 'Asia/Tehran'
        ..['push_notifications'] = false
        ..['auto_archive_days'] = 30
        ..['ai_temperature'] = 0.7;

      final patch = base.diffFrom(draft);

      expect(patch, {'timezone': 'Asia/Tehran', 'push_notifications': false});
    });

    test('diffFrom is empty when draft equals the loaded settings', () {
      const base = UserSettings(aiTemperature: 0.7);
      expect(base.diffFrom(base.toPatchJson()), isEmpty);
    });
  });

  group('profilePatch', () {
    const user = AppUser(
      id: 'u-1',
      email: 'ali@example.com',
      firstName: 'Ali',
      lastName: 'Rezaei',
      timezone: 'Asia/Tehran',
    );

    test('sends only changed, trimmed fields', () {
      final patch = profilePatch(
        user,
        firstName: '  Ali  ',
        lastName: 'Ahmadi',
        timezone: ' Europe/Berlin ',
      );
      expect(patch, {'last_name': 'Ahmadi', 'timezone': 'Europe/Berlin'});
    });

    test('ignores an empty timezone and returns empty when unchanged', () {
      expect(
        profilePatch(user, firstName: 'Ali', lastName: 'Rezaei', timezone: '   '),
        isEmpty,
      );
    });
  });

  group('UserSessionInfo', () {
    test('fromJson parses a full session row', () {
      final session = UserSessionInfo.fromJson({
        'id': 's-1',
        'session_key': 'abc123',
        'ip_address': '127.0.0.1',
        'user_agent': 'Mozilla/5.0 Chrome',
        'created_at': '2026-12-19T08:00:00Z',
        'expires_at': '2027-01-18T08:00:00Z',
        'revoked_at': null,
        'is_current': true,
      });

      expect(session.id, 's-1');
      expect(session.sessionKey, 'abc123');
      expect(session.ipAddress, '127.0.0.1');
      expect(session.userAgent, 'Mozilla/5.0 Chrome');
      expect(session.createdAt, isNotNull);
      expect(session.expiresAt, isNotNull);
      expect(session.revokedAt, isNull);
      expect(session.isCurrent, isTrue);
    });

    test('fromJson tolerates nulls', () {
      final session = UserSessionInfo.fromJson({
        'id': 's-2',
        'ip_address': null,
        'user_agent': null,
        'created_at': null,
        'is_current': null,
      });

      expect(session.id, 's-2');
      expect(session.ipAddress, isNull);
      expect(session.userAgent, '');
      expect(session.createdAt, isNull);
      expect(session.isCurrent, isFalse);
    });
  });
}
