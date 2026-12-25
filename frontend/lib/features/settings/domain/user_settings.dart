import '../../../core/utils/parsing.dart';
import '../../auth/domain/app_user.dart';
import '../../../core/utils/money.dart';

/// Owner preferences from `/core/settings/` (UserSettingsSerializer).
/// Every field is writable on the backend (`read_only_fields = []`).
class UserSettings {
  const UserSettings({
    this.timezone = 'UTC',
    this.locale = 'en-US',
    this.weekStartDay = 0,
    this.dateFormat = 'YYYY-MM-DD',
    this.timeFormat = 'HH:mm',
    this.datetimeFormat = 'YYYY-MM-DD HH:mm',
    this.defaultCurrency = defaultCurrencyCode,
    this.emailNotifications = true,
    this.pushNotifications = true,
    this.taskReminders = true,
    this.deadlineReminders = true,
    this.calendarReminders = true,
    this.budgetAlerts = true,
    this.goalReminders = true,
    this.habitReminders = true,
    this.aiApprovalRequests = true,
    this.defaultTaskDuration = 60,
    this.showCompletedTasks = true,
    this.autoArchiveCompleted = false,
    this.autoArchiveDays = 30,
    this.aiEnabled = true,
    this.aiModel = 'gpt-4o',
    this.aiTemperature = 0.7,
    this.aiMaxTokens = 4000,
    this.aiAutoExecuteRead = true,
    this.aiAutoExecuteControlled = false,
    this.aiRequireApprovalSensitive = true,
    this.analyticsEnabled = true,
    this.crashReporting = true,
    this.dataSharing = false,
    this.dockConfig = const {},
  });

  final String timezone;
  final String locale;

  /// ISO weekday: 0 = Monday … 6 = Sunday.
  final int weekStartDay;
  final String dateFormat;
  final String timeFormat;
  final String datetimeFormat;
  final String defaultCurrency;
  final bool emailNotifications;
  final bool pushNotifications;
  final bool taskReminders;
  final bool deadlineReminders;
  final bool calendarReminders;
  final bool budgetAlerts;
  final bool goalReminders;
  final bool habitReminders;
  final bool aiApprovalRequests;
  final int defaultTaskDuration;
  final bool showCompletedTasks;
  final bool autoArchiveCompleted;
  final int autoArchiveDays;
  final bool aiEnabled;
  final String aiModel;
  final double aiTemperature;
  final int aiMaxTokens;
  final bool aiAutoExecuteRead;
  final bool aiAutoExecuteControlled;
  final bool aiRequireApprovalSensitive;
  final bool analyticsEnabled;
  final bool crashReporting;
  final bool dataSharing;
  final Map<String, dynamic> dockConfig;

  factory UserSettings.fromJson(Map<String, dynamic> json) => UserSettings(
        timezone: stringOrNull(json['timezone']) ?? 'UTC',
        locale: stringOrNull(json['locale']) ?? 'en-US',
        weekStartDay: intOrNull(json['week_start_day']) ?? 0,
        dateFormat: stringOrNull(json['date_format']) ?? 'YYYY-MM-DD',
        timeFormat: stringOrNull(json['time_format']) ?? 'HH:mm',
        datetimeFormat:
            stringOrNull(json['datetime_format']) ?? 'YYYY-MM-DD HH:mm',
        defaultCurrency:
            stringOrNull(json['default_currency']) ?? defaultCurrencyCode,
        emailNotifications: boolOr(json['email_notifications'], fallback: true),
        pushNotifications: boolOr(json['push_notifications'], fallback: true),
        taskReminders: boolOr(json['task_reminders'], fallback: true),
        deadlineReminders: boolOr(json['deadline_reminders'], fallback: true),
        calendarReminders: boolOr(json['calendar_reminders'], fallback: true),
        budgetAlerts: boolOr(json['budget_alerts'], fallback: true),
        goalReminders: boolOr(json['goal_reminders'], fallback: true),
        habitReminders: boolOr(json['habit_reminders'], fallback: true),
        aiApprovalRequests:
            boolOr(json['ai_approval_requests'], fallback: true),
        defaultTaskDuration: intOrNull(json['default_task_duration']) ?? 60,
        showCompletedTasks:
            boolOr(json['show_completed_tasks'], fallback: true),
        autoArchiveCompleted: boolOr(json['auto_archive_completed']),
        autoArchiveDays: intOrNull(json['auto_archive_days']) ?? 30,
        aiEnabled: boolOr(json['ai_enabled'], fallback: true),
        aiModel: stringOrNull(json['ai_model']) ?? 'gpt-4o',
        aiTemperature: doubleOrNull(json['ai_temperature']) ?? 0.7,
        aiMaxTokens: intOrNull(json['ai_max_tokens']) ?? 4000,
        aiAutoExecuteRead: boolOr(json['ai_auto_execute_read'], fallback: true),
        aiAutoExecuteControlled: boolOr(json['ai_auto_execute_controlled']),
        aiRequireApprovalSensitive:
            boolOr(json['ai_require_approval_sensitive'], fallback: true),
        analyticsEnabled: boolOr(json['analytics_enabled'], fallback: true),
        crashReporting: boolOr(json['crash_reporting'], fallback: true),
        dataSharing: boolOr(json['data_sharing']),
        dockConfig: json['dock_config'] is Map
            ? Map<String, dynamic>.from(json['dock_config'] as Map)
            : const {},
      );

  /// Wire payload for PATCH/PUT — exactly the serializer's writable fields.
  Map<String, dynamic> toPatchJson() => {
        'timezone': timezone,
        'locale': locale,
        'week_start_day': weekStartDay,
        'date_format': dateFormat,
        'time_format': timeFormat,
        'datetime_format': datetimeFormat,
        'default_currency': defaultCurrency,
        'email_notifications': emailNotifications,
        'push_notifications': pushNotifications,
        'task_reminders': taskReminders,
        'deadline_reminders': deadlineReminders,
        'calendar_reminders': calendarReminders,
        'budget_alerts': budgetAlerts,
        'goal_reminders': goalReminders,
        'habit_reminders': habitReminders,
        'ai_approval_requests': aiApprovalRequests,
        'default_task_duration': defaultTaskDuration,
        'show_completed_tasks': showCompletedTasks,
        'auto_archive_completed': autoArchiveCompleted,
        'auto_archive_days': autoArchiveDays,
        'ai_enabled': aiEnabled,
        'ai_model': aiModel,
        'ai_temperature': aiTemperature,
        'ai_max_tokens': aiMaxTokens,
        'ai_auto_execute_read': aiAutoExecuteRead,
        'ai_auto_execute_controlled': aiAutoExecuteControlled,
        'ai_require_approval_sensitive': aiRequireApprovalSensitive,
        'analytics_enabled': analyticsEnabled,
        'crash_reporting': crashReporting,
        'data_sharing': dataSharing,
      };

  /// Keys in [draft] whose value differs from this settings object.
  Map<String, dynamic> diffFrom(Map<String, dynamic> draft) {
    final current = toPatchJson();
    return {
      for (final entry in draft.entries)
        if (current[entry.key] != entry.value) entry.key: entry.value,
    };
  }
}

/// Profile PATCH body for `/identity/me/`; only changed, non-empty fields.
Map<String, dynamic> profilePatch(
  AppUser user, {
  required String firstName,
  required String lastName,
  required String timezone,
}) {
  final patch = <String, dynamic>{};
  if (firstName.trim() != user.firstName) {
    patch['first_name'] = firstName.trim();
  }
  if (lastName.trim() != user.lastName) {
    patch['last_name'] = lastName.trim();
  }
  final tz = timezone.trim();
  if (tz.isNotEmpty && tz != (user.timezone ?? '')) {
    patch['timezone'] = tz;
  }
  return patch;
}

/// One row from `/identity/me/sessions/` (UserSessionSerializer).
class UserSessionInfo {
  const UserSessionInfo({
    required this.id,
    this.sessionKey = '',
    this.ipAddress,
    this.userAgent = '',
    this.createdAt,
    this.expiresAt,
    this.revokedAt,
    this.isCurrent = false,
  });

  final String id;
  final String sessionKey;
  final String? ipAddress;
  final String userAgent;
  final DateTime? createdAt;
  final DateTime? expiresAt;
  final DateTime? revokedAt;
  final bool isCurrent;

  factory UserSessionInfo.fromJson(Map<String, dynamic> json) =>
      UserSessionInfo(
        id: (json['id'] ?? '').toString(),
        sessionKey: (json['session_key'] ?? '').toString(),
        ipAddress: stringOrNull(json['ip_address']),
        userAgent: (json['user_agent'] ?? '').toString(),
        createdAt: parseApiDateTime(json['created_at']),
        expiresAt: parseApiDateTime(json['expires_at']),
        revokedAt: parseApiDateTime(json['revoked_at']),
        isCurrent: json['is_current'] == true,
      );
}

/// Personal access token metadata (secret is shown once at creation).
class PersonalAccessTokenInfo {
  const PersonalAccessTokenInfo({
    required this.id,
    required this.name,
    this.prefix = '',
    this.scopes = const [],
    this.expiresAt,
    this.lastUsedAt,
    this.revokedAt,
    this.isActive = true,
    this.createdAt,
    this.plaintext,
  });

  final String id;
  final String name;
  final String prefix;
  final List<String> scopes;
  final DateTime? expiresAt;
  final DateTime? lastUsedAt;
  final DateTime? revokedAt;
  final bool isActive;
  final DateTime? createdAt;

  /// Only present in the create response; never stored or listed.
  final String? plaintext;

  bool get canWrite => scopes.contains('write');

  factory PersonalAccessTokenInfo.fromJson(Map<String, dynamic> json) =>
      PersonalAccessTokenInfo(
        id: (json['id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        prefix: (json['prefix'] ?? '').toString(),
        scopes: [
          for (final s in (json['scopes'] as List? ?? const [])) s.toString(),
        ],
        expiresAt: parseApiDateTime(json['expires_at']),
        lastUsedAt: parseApiDateTime(json['last_used_at']),
        revokedAt: parseApiDateTime(json['revoked_at']),
        isActive: json['is_active'] == true,
        createdAt: parseApiDateTime(json['created_at']),
        plaintext: stringOrNull(json['token']),
      );
}
