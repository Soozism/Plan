import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/motif.dart';
import '../../../core/design_system/components/fields.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/di/preferences.dart';
import '../../../core/errors/error_copy.dart';
import '../../auth/domain/app_user.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../phase6/presentation/phase6_pages.dart' show HardeningPanel;
import '../domain/user_settings.dart';
import 'settings_controller.dart';
import '../../../core/utils/clipboard.dart';
import '../../../core/utils/jalali.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      children: [
        PageHeader(title: l10n.navSettings, subtitle: l10n.settingsSubtitle),
        const SizedBox(height: Space.lg),
        LayoutBuilder(builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          const left = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _AppearancePanel(),
              SizedBox(height: Space.lg),
              _PreferencesPanel(),
            ],
          );
          const right = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ProfilePanel(),
              SizedBox(height: Space.lg),
              _SecurityPanel(),
              SizedBox(height: Space.lg),
              HardeningPanel(),
              SizedBox(height: Space.lg),
              _AccountPanel(),
            ],
          );
          if (!wide) {
            return const Column(
                children: [left, SizedBox(height: Space.lg), right]);
          }
          return const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: left),
              SizedBox(width: Space.lg),
              Expanded(child: right),
            ],
          );
        }),
        const SizedBox(height: Space.xl),
      ],
    );
  }
}

class _AppearancePanel extends ConsumerWidget {
  const _AppearancePanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final prefs = ref.watch(prefsProvider).value ?? const PrefsState();
    return AppPanel(
      title: l10n.settingsAppearanceTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.settingsThemeLabel, style: t.label),
          const SizedBox(height: Space.xs),
          _Segmented<ThemeMode>(
            value: prefs.themeMode,
            options: [
              (ThemeMode.system, l10n.settingsThemeSystem),
              (ThemeMode.light, l10n.settingsThemeLight),
              (ThemeMode.dark, l10n.settingsThemeDark),
            ],
            onChanged: (mode) =>
                ref.read(prefsProvider.notifier).setThemeMode(mode),
          ),
          const SizedBox(height: Space.lg),
          Text(l10n.settingsLanguageLabel, style: t.label),
          const SizedBox(height: Space.xs),
          _Segmented<String>(
            value: prefs.localeCode,
            options: [
              ('en', l10n.settingsLanguageEnglish),
              ('fa', l10n.settingsLanguagePersian),
            ],
            onChanged: (code) =>
                ref.read(prefsProvider.notifier).setLocale(code),
          ),
          const SizedBox(height: Space.lg),
          const _MiniShellPreview(),
          const SizedBox(height: Space.md),
          Text(l10n.settingsAppearanceHint, style: t.caption),
        ],
      ),
    );
  }
}

class _AccountPanel extends ConsumerWidget {
  const _AccountPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final prefs = ref.watch(prefsProvider).value ?? const PrefsState();
    final auth = ref.watch(authControllerProvider);
    final user = auth is AuthAuthenticated ? auth.user : null;

    return AppPanel(
      title: l10n.settingsAccountTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppAvatar(name: user?.fullName ?? '?', id: user?.id, size: 40),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user?.fullName ?? '—',
                        style: t.heading, overflow: TextOverflow.ellipsis),
                    Text(user?.email ?? '',
                        style: t.bodySecondary,
                        overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              if (user != null)
                AppBadge(
                  label: user.isVerified
                      ? l10n.settingsVerified
                      : l10n.settingsUnverified,
                  tone: user.isVerified ? BadgeTone.success : BadgeTone.warning,
                  dot: true,
                ),
            ],
          ),
          const SizedBox(height: Space.lg),
          if (user?.timezone != null)
            _InfoRow(label: l10n.settingsTimezoneLabel, value: user!.timezone!),
          _InfoRow(
              label: l10n.settingsLocaleLabel,
              value: user?.locale ?? prefs.localeCode),
          const SizedBox(height: Space.lg),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              label: l10n.signOut,
              icon: Icons.logout_rounded,
              variant: AppButtonVariant.secondary,
              onPressed: () =>
                  ref.read(authControllerProvider.notifier).logout(),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfilePanel extends ConsumerWidget {
  const _ProfilePanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return AppPanel(
      title: l10n.settingsProfileTitle,
      child: AsyncRegion<AppUser>(
        value: ref.watch(profileProvider),
        onRetry: () => ref.invalidate(profileProvider),
        loading: const SkeletonBlock(height: 150),
        builder: (user) => _ProfileForm(
          key: ValueKey(
              '${user.id}|${user.firstName}|${user.lastName}|${user.timezone ?? ''}'),
          user: user,
        ),
      ),
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({super.key, required this.user});

  final AppUser user;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  late final TextEditingController _firstName =
      TextEditingController(text: widget.user.firstName);
  late final TextEditingController _lastName =
      TextEditingController(text: widget.user.lastName);
  late final TextEditingController _timezone =
      TextEditingController(text: widget.user.timezone ?? 'UTC');
  bool _saving = false;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _timezone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final patch = profilePatch(
      widget.user,
      firstName: _firstName.text,
      lastName: _lastName.text,
      timezone: _timezone.text,
    );
    if (patch.isEmpty) {
      _snack(context, l10n.settingsNoChanges);
      return;
    }
    setState(() => _saving = true);
    final error = await saveProfile(ref, patch);
    if (!mounted) {
      return;
    }
    setState(() => _saving = false);
    _snack(
        context,
        error == null
            ? l10n.settingsProfileSaved
            : localizedErrorMessage(l10n, error));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final canSave = _timezone.text.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(label: l10n.peopleFirstNameLabel, controller: _firstName),
        const SizedBox(height: Space.md),
        AppTextField(label: l10n.peopleLastNameLabel, controller: _lastName),
        const SizedBox(height: Space.md),
        AppTextField(
          label: l10n.settingsTimezoneLabel,
          controller: _timezone,
          helper: l10n.settingsProfileHint,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: Space.lg),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            label: l10n.settingsSaveProfile,
            loading: _saving,
            onPressed: _saving || !canSave ? null : _save,
          ),
        ),
      ],
    );
  }
}

class _PreferencesPanel extends ConsumerWidget {
  const _PreferencesPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return AppPanel(
      title: l10n.settingsPreferencesTitle,
      child: AsyncRegion<UserSettings>(
        value: ref.watch(settingsProvider),
        onRetry: () => ref.invalidate(settingsProvider),
        loading: const SkeletonBlock(height: 260),
        builder: (settings) =>
            _PreferencesForm(key: ValueKey(settings), settings: settings),
      ),
    );
  }
}

class _PreferencesForm extends ConsumerStatefulWidget {
  const _PreferencesForm({super.key, required this.settings});

  final UserSettings settings;

  @override
  ConsumerState<_PreferencesForm> createState() => _PreferencesFormState();
}

class _PreferencesFormState extends ConsumerState<_PreferencesForm> {
  late Map<String, dynamic> _draft = widget.settings.toPatchJson();
  late final TextEditingController _timezone =
      TextEditingController(text: widget.settings.timezone);
  late final TextEditingController _currency =
      TextEditingController(text: widget.settings.defaultCurrency);
  late final TextEditingController _aiModel =
      TextEditingController(text: widget.settings.aiModel);
  late final TextEditingController _duration = TextEditingController(
      text: widget.settings.defaultTaskDuration.toString());
  late final TextEditingController _archiveDays =
      TextEditingController(text: widget.settings.autoArchiveDays.toString());
  late final TextEditingController _temperature =
      TextEditingController(text: widget.settings.aiTemperature.toString());
  late final TextEditingController _maxTokens =
      TextEditingController(text: widget.settings.aiMaxTokens.toString());
  bool _saving = false;

  @override
  void dispose() {
    _timezone.dispose();
    _currency.dispose();
    _aiModel.dispose();
    _duration.dispose();
    _archiveDays.dispose();
    _temperature.dispose();
    _maxTokens.dispose();
    super.dispose();
  }

  bool get _requiredFilled =>
      _timezone.text.trim().isNotEmpty &&
      _currency.text.trim().isNotEmpty &&
      _aiModel.text.trim().isNotEmpty;

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final duration = int.tryParse(_duration.text.trim());
    final archiveDays = int.tryParse(_archiveDays.text.trim());
    final temperature = double.tryParse(_temperature.text.trim());
    final maxTokens = int.tryParse(_maxTokens.text.trim());
    if (duration == null ||
        archiveDays == null ||
        temperature == null ||
        maxTokens == null) {
      _snack(context, l10n.settingsInvalidNumber);
      return;
    }
    final draft = <String, dynamic>{
      ..._draft,
      'timezone': _timezone.text.trim(),
      'default_currency': _currency.text.trim().toUpperCase(),
      'ai_model': _aiModel.text.trim(),
      'default_task_duration': duration,
      'auto_archive_days': archiveDays,
      'ai_temperature': temperature,
      'ai_max_tokens': maxTokens,
    };
    final patch = widget.settings.diffFrom(draft);
    if (patch.isEmpty) {
      _snack(context, l10n.settingsNoChanges);
      return;
    }
    setState(() => _saving = true);
    final error = await saveSettings(ref, patch);
    if (!mounted) {
      return;
    }
    setState(() => _saving = false);
    if (error == null) {
      _snack(context, l10n.settingsSaved);
    } else {
      _revert();
      _snack(context, localizedErrorMessage(l10n, error));
    }
  }

  void _revert() {
    final settings = widget.settings;
    setState(() {
      _draft = settings.toPatchJson();
      _timezone.text = settings.timezone;
      _currency.text = settings.defaultCurrency;
      _aiModel.text = settings.aiModel;
      _duration.text = settings.defaultTaskDuration.toString();
      _archiveDays.text = settings.autoArchiveDays.toString();
      _temperature.text = settings.aiTemperature.toString();
      _maxTokens.text = settings.aiMaxTokens.toString();
    });
  }

  void _set(String key, Object? value) => setState(() => _draft[key] = value);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = _draft['locale'] as String;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SubHeading(l10n.settingsRegionalTitle),
        AppTextField(
          label: l10n.settingsTimezoneLabel,
          controller: _timezone,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: Space.md),
        _Select<String>(
          label: l10n.settingsLocaleLabel,
          value: locale,
          items: _withCurrent(locale, [
            ('en-US', l10n.settingsLocaleEnglishUS),
            ('fa-IR', l10n.settingsLocalePersianIran),
          ]),
          onChanged: (value) => _set('locale', value),
        ),
        const SizedBox(height: Space.md),
        _Select<int>(
          label: l10n.settingsWeekStartLabel,
          value: _draft['week_start_day'] as int,
          // Saturday-first display order; values stay 0=Monday..6=Sunday.
          // The calendar itself always starts on Saturday (Jalali week).
          items: [
            (5, l10n.peopleWeekdaySaturday),
            (6, l10n.peopleWeekdaySunday),
            (0, l10n.peopleWeekdayMonday),
            (1, l10n.peopleWeekdayTuesday),
            (2, l10n.peopleWeekdayWednesday),
            (3, l10n.peopleWeekdayThursday),
            (4, l10n.peopleWeekdayFriday),
          ],
          onChanged: (value) => _set('week_start_day', value),
        ),
        const SizedBox(height: Space.md),
        _Select<String>(
          label: l10n.settingsDateFormatLabel,
          value: _draft['date_format'] as String,
          items: _withCurrent(_draft['date_format'] as String, const [
            ('YYYY-MM-DD', 'YYYY-MM-DD'),
            ('DD/MM/YYYY', 'DD/MM/YYYY'),
            ('MM/DD/YYYY', 'MM/DD/YYYY'),
          ]),
          onChanged: (value) => _set('date_format', value),
        ),
        const SizedBox(height: Space.md),
        _Select<String>(
          label: l10n.settingsTimeFormatLabel,
          value: _draft['time_format'] as String,
          items: _withCurrent(_draft['time_format'] as String, const [
            ('HH:mm', 'HH:mm'),
            ('hh:mm A', 'hh:mm A'),
          ]),
          onChanged: (value) => _set('time_format', value),
        ),
        const SizedBox(height: Space.md),
        _Select<String>(
          label: l10n.settingsDatetimeFormatLabel,
          value: _draft['datetime_format'] as String,
          items: _withCurrent(_draft['datetime_format'] as String, const [
            ('YYYY-MM-DD HH:mm', 'YYYY-MM-DD HH:mm'),
            ('DD/MM/YYYY HH:mm', 'DD/MM/YYYY HH:mm'),
          ]),
          onChanged: (value) => _set('datetime_format', value),
        ),
        const SizedBox(height: Space.md),
        AppCurrencyField(
          label: l10n.settingsDefaultCurrencyLabel,
          value: _currency.text,
          onChanged: (code) => setState(() => _currency.text = code),
        ),
        const SizedBox(height: Space.lg),
        _SubHeading(l10n.settingsNotificationsTitle),
        for (final (key, label) in [
          ('email_notifications', l10n.settingsEmailNotifications),
          ('push_notifications', l10n.settingsPushNotifications),
          ('task_reminders', l10n.settingsTaskReminders),
          ('deadline_reminders', l10n.settingsDeadlineReminders),
          ('calendar_reminders', l10n.settingsCalendarReminders),
          ('budget_alerts', l10n.settingsBudgetAlerts),
          ('goal_reminders', l10n.settingsGoalReminders),
          ('habit_reminders', l10n.settingsHabitReminders),
        ])
          _ToggleRow(
            label: label,
            value: _draft[key] as bool,
            onChanged: (value) => _set(key, value),
          ),
        const SizedBox(height: Space.lg),
        _SubHeading(l10n.settingsTasksTitle),
        _ToggleRow(
          label: l10n.settingsShowCompleted,
          value: _draft['show_completed_tasks'] as bool,
          onChanged: (value) => _set('show_completed_tasks', value),
        ),
        _ToggleRow(
          label: l10n.settingsAutoArchive,
          value: _draft['auto_archive_completed'] as bool,
          onChanged: (value) => _set('auto_archive_completed', value),
        ),
        const SizedBox(height: Space.sm),
        AppTextField(
          label: l10n.settingsAutoArchiveDays,
          controller: _archiveDays,
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: Space.md),
        AppTextField(
          label: l10n.settingsDefaultDuration,
          controller: _duration,
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: Space.lg),
        _SubHeading(l10n.settingsAiTitle),
        _ToggleRow(
          label: l10n.settingsAiEnabled,
          value: _draft['ai_enabled'] as bool,
          onChanged: (value) => _set('ai_enabled', value),
        ),
        const SizedBox(height: Space.sm),
        AppTextField(
          label: l10n.settingsAiModel,
          controller: _aiModel,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: Space.md),
        AppTextField(
          label: l10n.settingsAiTemperature,
          controller: _temperature,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: Space.md),
        AppTextField(
          label: l10n.settingsAiMaxTokens,
          controller: _maxTokens,
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: Space.sm),
        _ToggleRow(
          label: l10n.settingsAiApprovalRequests,
          value: _draft['ai_approval_requests'] as bool,
          onChanged: (value) => _set('ai_approval_requests', value),
        ),
        _ToggleRow(
          label: l10n.settingsAiAutoRead,
          value: _draft['ai_auto_execute_read'] as bool,
          onChanged: (value) => _set('ai_auto_execute_read', value),
        ),
        _ToggleRow(
          label: l10n.settingsAiAutoControlled,
          value: _draft['ai_auto_execute_controlled'] as bool,
          onChanged: (value) => _set('ai_auto_execute_controlled', value),
        ),
        _ToggleRow(
          label: l10n.settingsAiApprovalSensitive,
          value: _draft['ai_require_approval_sensitive'] as bool,
          onChanged: (value) => _set('ai_require_approval_sensitive', value),
        ),
        const SizedBox(height: Space.lg),
        _SubHeading(l10n.settingsPrivacyTitle),
        _ToggleRow(
          label: l10n.settingsAnalytics,
          value: _draft['analytics_enabled'] as bool,
          onChanged: (value) => _set('analytics_enabled', value),
        ),
        _ToggleRow(
          label: l10n.settingsCrashReporting,
          value: _draft['crash_reporting'] as bool,
          onChanged: (value) => _set('crash_reporting', value),
        ),
        _ToggleRow(
          label: l10n.settingsDataSharing,
          value: _draft['data_sharing'] as bool,
          onChanged: (value) => _set('data_sharing', value),
        ),
        const SizedBox(height: Space.lg),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            label: l10n.settingsSavePreferences,
            icon: Icons.save_rounded,
            loading: _saving,
            onPressed: _saving || !_requiredFilled ? null : _save,
          ),
        ),
      ],
    );
  }
}

class _SecurityPanel extends ConsumerWidget {
  const _SecurityPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    return AppPanel(
      title: l10n.settingsSecurityTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SubHeading(l10n.settingsChangePasswordTitle),
          const _ChangePasswordForm(),
          const SizedBox(height: Space.lg),
          Divider(height: 1, color: context.colors.divider),
          const SizedBox(height: Space.lg),
          _SubHeading(l10n.settingsSessionsTitle),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              label: l10n.settingsRevokeAll,
              icon: Icons.devices_other_rounded,
              variant: AppButtonVariant.secondary,
              onPressed: () => _revokeAll(context, ref),
            ),
          ),
          const SizedBox(height: Space.sm),
          AsyncRegion<List<UserSessionInfo>>(
            value: ref.watch(sessionsProvider),
            onRetry: () => ref.invalidate(sessionsProvider),
            loading: const SkeletonRows(rows: 3),
            builder: (sessions) => sessions.isEmpty
                ? Text(l10n.settingsSessionsEmpty, style: t.bodySecondary)
                : Column(
                    children: [
                      for (final session in sessions)
                        _SessionRow(
                          session: session,
                          onRevoke: session.isCurrent
                              ? null
                              : () => _revoke(context, ref, session),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: Space.lg),
          Divider(height: 1, color: context.colors.divider),
          const SizedBox(height: Space.lg),
          const _TokensSection(),
        ],
      ),
    );
  }

  Future<void> _revokeAll(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final ok = await _confirm(
      context,
      title: l10n.settingsRevokeAllTitle,
      body: l10n.settingsRevokeAllBody,
      confirmLabel: l10n.settingsRevokeAll,
    );
    if (!ok) {
      return;
    }
    final error = await revokeAllSessions(ref);
    if (!context.mounted) {
      return;
    }
    _snack(
      context,
      error == null
          ? l10n.settingsRevokeAllDone
          : localizedErrorMessage(l10n, error),
    );
  }

  Future<void> _revoke(
      BuildContext context, WidgetRef ref, UserSessionInfo session) async {
    final l10n = AppLocalizations.of(context);
    final ok = await _confirm(
      context,
      title: l10n.settingsRevokeSessionTitle,
      body: l10n.settingsRevokeSessionBody,
      confirmLabel: l10n.settingsRevokeSession,
    );
    if (!ok) {
      return;
    }
    final error = await revokeSession(ref, session.id);
    if (!context.mounted) {
      return;
    }
    _snack(
      context,
      error == null
          ? l10n.settingsSessionRevoked
          : localizedErrorMessage(l10n, error),
    );
  }
}

class _ChangePasswordForm extends ConsumerStatefulWidget {
  const _ChangePasswordForm();

  @override
  ConsumerState<_ChangePasswordForm> createState() =>
      _ChangePasswordFormState();
}

class _ChangePasswordFormState extends ConsumerState<_ChangePasswordForm> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  String? _currentError;
  String? _nextError;
  String? _confirmError;
  bool _saving = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final current = _current.text;
    final next = _next.text;
    final confirm = _confirm.text;
    setState(() {
      _currentError = current.isEmpty ? l10n.validationPasswordRequired : null;
      _nextError = next.length < 8 ? l10n.validationPasswordShort : null;
      _confirmError = next != confirm ? l10n.validationPasswordMismatch : null;
    });
    if (_currentError != null || _nextError != null || _confirmError != null) {
      return;
    }
    setState(() => _saving = true);
    final error = await changePassword(
      ref,
      currentPassword: current,
      newPassword: next,
      newPasswordConfirm: confirm,
    );
    if (!mounted) {
      return;
    }
    setState(() => _saving = false);
    if (error == null) {
      _current.clear();
      _next.clear();
      _confirm.clear();
      setState(() {
        _currentError = null;
        _nextError = null;
        _confirmError = null;
      });
      _snack(context, l10n.settingsPasswordChanged);
    } else {
      _snack(context, localizedErrorMessage(l10n, error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          label: l10n.settingsCurrentPassword,
          controller: _current,
          obscureText: true,
          errorText: _currentError,
        ),
        const SizedBox(height: Space.md),
        AppTextField(
          label: l10n.newPasswordLabel,
          controller: _next,
          obscureText: true,
          errorText: _nextError,
        ),
        const SizedBox(height: Space.md),
        AppTextField(
          label: l10n.confirmPasswordLabel,
          controller: _confirm,
          obscureText: true,
          errorText: _confirmError,
        ),
        const SizedBox(height: Space.lg),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            label: l10n.settingsChangePasswordCta,
            loading: _saving,
            onPressed: _saving ? null : _submit,
          ),
        ),
      ],
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.session, this.onRevoke});

  final UserSessionInfo session;
  final VoidCallback? onRevoke;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final created = session.createdAt;
    final expires = session.expiresAt;
    final agent = session.userAgent.trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  agent.isEmpty ? (session.ipAddress ?? '—') : agent,
                  style: t.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: Space.xs),
                Wrap(
                  spacing: Space.sm,
                  runSpacing: Space.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (session.isCurrent)
                      AppBadge(
                        label: l10n.settingsSessionCurrent,
                        tone: BadgeTone.success,
                        dot: true,
                      ),
                    if (session.ipAddress != null)
                      Text(l10n.settingsSessionIp(session.ipAddress!),
                          style: t.caption),
                    if (created != null)
                      Text(
                          l10n.settingsSessionStarted(
                              formatAppDateTime(created, locale)),
                          style: t.caption),
                    if (expires != null)
                      Text(
                          l10n.settingsSessionExpires(
                              formatAppDateTime(expires, locale)),
                          style: t.caption),
                  ],
                ),
              ],
            ),
          ),
          if (onRevoke != null)
            AppIconButton(
              icon: Icons.block_rounded,
              tooltip: l10n.settingsRevokeSession,
              danger: true,
              onPressed: onRevoke,
            ),
        ],
      ),
    );
  }
}

class _SubHeading extends StatelessWidget {
  const _SubHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.sm),
      child: Text(text, style: context.type.heading),
    );
  }
}

class _Select<T> extends StatelessWidget {
  const _Select({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<(T, String)> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: t.label.copyWith(color: c.textSecondary)),
        const SizedBox(height: Space.labelGap),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: Radii.allSm,
            border: Border.all(color: c.borderStrong),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              isExpanded: true,
              isDense: true,
              dropdownColor: c.surfaceRaised,
              icon: Icon(Icons.keyboard_arrow_down_rounded,
                  size: 18, color: c.textTertiary),
              style: t.body.copyWith(color: c.textPrimary),
              items: [
                for (final (v, text) in items)
                  DropdownMenuItem<T>(
                    value: v,
                    child: Text(text,
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) {
                if (v != null) {
                  onChanged(v);
                }
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow(
      {required this.label, required this.value, required this.onChanged});

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return InkWell(
      borderRadius: Radii.allSm,
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(child: Text(label, style: t.body)),
            const SizedBox(width: Space.md),
            Semantics(
              button: true,
              toggled: value,
              label: label,
              child: AnimatedContainer(
                duration: Motion.fast,
                curve: Motion.standard,
                width: 38,
                height: 22,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: value ? c.accent : c.surfaceSunken,
                  borderRadius: Radii.allFull,
                  border: Border.all(color: value ? c.accent : c.borderStrong),
                ),
                child: AnimatedAlign(
                  duration: Motion.fast,
                  curve: Motion.standard,
                  alignment: value
                      ? AlignmentDirectional.centerEnd
                      : AlignmentDirectional.centerStart,
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: value ? Colors.white : c.textTertiary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Segmented<T> extends StatelessWidget {
  const _Segmented(
      {required this.value, required this.options, required this.onChanged});
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: c.surfaceSunken,
        borderRadius: Radii.allMd,
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          for (final (v, label) in options)
            Expanded(
              child: Material(
                color: value == v ? c.surface : Colors.transparent,
                borderRadius: Radii.allSm,
                child: InkWell(
                  borderRadius: Radii.allSm,
                  onTap: () => onChanged(v),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: 7, horizontal: 8),
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.label.copyWith(
                        color: value == v ? c.textPrimary : c.textSecondary,
                        fontWeight:
                            value == v ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(width: 100, child: Text(label, style: t.label)),
          Expanded(child: Text(value, style: t.body)),
        ],
      ),
    );
  }
}

List<(T, String)> _withCurrent<T>(T current, List<(T, String)> items) =>
    items.any((item) => item.$1 == current)
        ? items
        : [...items, (current, current.toString())];

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
}) async {
  final l10n = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: ctx.colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
      title: Text(title, style: ctx.type.sectionTitle),
      content: Text(body, style: ctx.type.bodySecondary),
      actions: [
        AppButton(
          label: l10n.cancel,
          variant: AppButtonVariant.ghost,
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
        AppButton(
          label: confirmLabel,
          variant: AppButtonVariant.danger,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
      ],
    ),
  );
  return ok ?? false;
}

void _snack(BuildContext context, String message) {
  ScaffoldMessenger.maybeOf(context)
      ?.showSnackBar(SnackBar(content: Text(message)));
}


/// Live mini-shell preview of the Daftar-e Shab room (appearance).
class _MiniShellPreview extends StatelessWidget {
  const _MiniShellPreview();
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return Container(
      height: 120,
      decoration: BoxDecoration(color: c.canvas, borderRadius: Radii.allMd, border: Border.all(color: c.border)),
      padding: const EdgeInsetsDirectional.fromSTEB(Space.md, Space.sm, Space.sm, Space.sm),
      child: Row(children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const BrandMark(size: 22),
          const SizedBox(height: Space.sm),
          for (var i = 0; i < 3; i++)
            Container(
              width: 64, height: 10,
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                color: i == 0 ? c.surfaceSelected : c.surfaceHover,
                borderRadius: Radii.allXs,
              ),
            ),
        ]),
        const SizedBox(width: Space.md),
        Expanded(child: Container(
          decoration: BoxDecoration(color: c.sheet, borderRadius: Radii.allLg, border: Border.all(color: c.border)),
          padding: const EdgeInsets.all(Space.md),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(AppLocalizations.of(context).daftarShab, style: t.heading),
            const SizedBox(height: Space.xs),
            Container(width: 72, height: 3, decoration: BoxDecoration(color: c.threadBright, borderRadius: Radii.allFull)),
            const SizedBox(height: Space.sm),
            Container(height: 10, decoration: BoxDecoration(color: c.surfaceHover, borderRadius: Radii.allXs)),
            const SizedBox(height: 6),
            Container(height: 10, width: 120, decoration: BoxDecoration(color: c.surfaceHover, borderRadius: Radii.allXs)),
          ]),
        )),
      ]),
    );
  }
}

/// Personal access tokens for MCP/API clients (Muse). The secret is
/// shown exactly once in a dialog with a copy button.
class _TokensSection extends ConsumerWidget {
  const _TokensSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SubHeading(l10n.settingsTokensTitle),
        Text(l10n.settingsTokensHint, style: t.bodySecondary),
        const SizedBox(height: Space.sm),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            label: l10n.settingsTokenCreate,
            icon: Icons.key_rounded,
            variant: AppButtonVariant.secondary,
            onPressed: () => _create(context, ref),
          ),
        ),
        const SizedBox(height: Space.sm),
        AsyncRegion<List<PersonalAccessTokenInfo>>(
          value: ref.watch(tokensProvider),
          onRetry: () => ref.invalidate(tokensProvider),
          loading: const SkeletonRows(rows: 2),
          builder: (tokens) => tokens.isEmpty
              ? Text(l10n.settingsTokensEmpty, style: t.bodySecondary)
              : Column(
                  children: [
                    for (final token in tokens)
                      _TokenRow(
                        token: token,
                        onRevoke: token.isActive
                            ? () => _revoke(context, ref, token)
                            : null,
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final nameController = TextEditingController(text: 'Muse MCP');
    var canWrite = true;
    var expiryDays = 90;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: ctx.colors.surface,
          surfaceTintColor: Colors.transparent,
          shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
          title: Text(l10n.settingsTokenCreate, style: ctx.type.sectionTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                label: l10n.settingsTokenName,
                hint: l10n.settingsTokenNameHint,
                controller: nameController,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.settingsTokenWrite, style: ctx.type.body),
                value: canWrite,
                onChanged: (v) => setState(() => canWrite = v),
              ),
              _Select<int>(
                label: l10n.settingsTokenExpiry,
                value: expiryDays,
                items: [
                  (30, l10n.settingsTokenExpiry30),
                  (90, l10n.settingsTokenExpiry90),
                  (365, l10n.settingsTokenExpiry365),
                  (0, l10n.settingsTokenExpiryNever),
                ],
                onChanged: (v) => setState(() => expiryDays = v),
              ),
            ],
          ),
          actions: [
            AppButton(
              label: l10n.cancel,
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
            AppButton(
              label: l10n.settingsTokenCreate,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final (created, error) = await createToken(
      ref,
      name: nameController.text.trim().isEmpty
          ? 'Muse MCP'
          : nameController.text.trim(),
      canWrite: canWrite,
      expiresInDays: expiryDays == 0 ? null : expiryDays,
    );
    if (!context.mounted) return;
    if (error != null || created?.plaintext == null) {
      _snack(context,
          error == null ? '—' : localizedErrorMessage(l10n, error));
      return;
    }
    final plaintext = created!.plaintext!;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
        title: Text(l10n.settingsTokenCreatedTitle,
            style: ctx.type.sectionTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.settingsTokenCreatedBody, style: ctx.type.bodySecondary),
            const SizedBox(height: Space.sm),
            SelectableText(plaintext,
                style: ctx.type.body.copyWith(fontFamily: 'monospace')),
          ],
        ),
        actions: [
          AppButton(
            label: l10n.settingsTokenCopy,
            icon: Icons.copy_rounded,
            variant: AppButtonVariant.secondary,
            onPressed: () async {
              final ok = await copyText(plaintext);
              if (ctx.mounted) {
                _snack(ctx, ok ? l10n.settingsTokenCopied : plaintext);
              }
            },
          ),
          AppButton(
            label: l10n.close,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  Future<void> _revoke(
      BuildContext context, WidgetRef ref, PersonalAccessTokenInfo token) async {
    final l10n = AppLocalizations.of(context);
    final ok = await _confirm(
      context,
      title: l10n.settingsTokenRevokeTitle,
      body: l10n.settingsTokenRevokeBody,
      confirmLabel: l10n.settingsTokenRevoke,
    );
    if (!ok || !context.mounted) return;
    final error = await revokeToken(ref, token.id);
    if (!context.mounted) return;
    _snack(
      context,
      error == null
          ? l10n.settingsTokenRevoked
          : localizedErrorMessage(l10n, error),
    );
  }
}

class _TokenRow extends StatelessWidget {
  const _TokenRow({required this.token, this.onRevoke});

  final PersonalAccessTokenInfo token;
  final VoidCallback? onRevoke;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(token.name, style: t.body),
                const SizedBox(height: Space.xs),
                Wrap(
                  spacing: Space.sm,
                  runSpacing: Space.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AppBadge(
                      label: token.canWrite
                          ? l10n.settingsTokenReadWrite
                          : l10n.settingsTokenReadOnly,
                      tone: token.isActive
                          ? BadgeTone.success
                          : BadgeTone.neutral,
                      dot: true,
                    ),
                    if (!token.isActive)
                      Text(l10n.settingsTokenInactive, style: t.caption),
                    Text('pos_pat_${token.prefix}…', style: t.caption),
                    Text(
                      token.lastUsedAt == null
                          ? l10n.settingsTokenNeverUsed
                          : '${l10n.settingsTokenLastUsed}: '
                              '${formatAppDateTime(token.lastUsedAt!, locale)}',
                      style: t.caption,
                    ),
                    if (token.expiresAt != null)
                      Text(
                        '${l10n.settingsTokenExpires}: '
                        '${formatAppDateTime(token.expiresAt!, locale)}',
                        style: t.caption,
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (onRevoke != null)
            AppIconButton(
              icon: Icons.block_rounded,
              tooltip: l10n.settingsTokenRevoke,
              danger: true,
              onPressed: onRevoke,
            ),
        ],
      ),
    );
  }
}
