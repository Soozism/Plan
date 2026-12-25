import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/design_system/components/buttons.dart';
import '../../core/design_system/tokens.dart';
import '../../core/design_system/typography.dart';
import '../../core/errors/app_error.dart';
import '../../core/errors/error_copy.dart';
import '../../features/finance/domain/finance.dart';
import '../../features/finance/presentation/finance_controller.dart';
import '../../features/goals/domain/goal.dart';
import '../../features/goals/presentation/goals_controller.dart';
import '../../features/habits/domain/habit.dart';
import '../../features/habits/presentation/habits_controller.dart';
import '../../features/notes/data/notes_repository.dart';
import '../../features/notes/domain/note.dart';
import '../../features/notes/presentation/notes_controller.dart';
import '../../features/people/domain/contact.dart';
import '../../features/people/presentation/people_controller.dart';
import '../../features/planner/domain/calendar_event.dart';
import '../../features/planner/domain/planner_task.dart';
import '../../features/planner/presentation/calendar_controller.dart';
import '../../features/planner/presentation/tasks_controller.dart';
import '../../features/projects/domain/project.dart';
import '../../features/projects/presentation/projects_controller.dart';
import '../../features/relations/domain/relations.dart';
import '../../features/relations/presentation/relations_providers.dart';
import '../localization/generated/app_localizations.dart';

/// The Orbit model: ONE composer creates anything, from anywhere.
///
/// No module page, no form dialog: type one line, see the parsed chips
/// (kind, amount, context room/project), press Enter. Context (current
/// Area room / Project workspace) is prefilled from where you opened it,
/// so metadata comes from place, not from dropdowns.
enum OrbitKind {
  task,
  expense,
  income,
  note,
  event,
  project,
  goal,
  habit,
  person,
  area,
}

class OrbitContext {
  const OrbitContext({this.areaId, this.projectId, this.goalId, this.label});
  final String? areaId;
  final String? projectId;
  final String? goalId;
  final String? label;

  bool get isEmpty => areaId == null && projectId == null && goalId == null;

  /// Derive context from the current route: /areas/:id, /projects/:id,
  /// /goals/:id. Everything else is context-free.
  static OrbitContext fromLocation(String location) {
    final seg = location.split('/').where((s) => s.isNotEmpty).toList();
    if (seg.length >= 2) {
      switch (seg.first) {
        case 'areas':
          return OrbitContext(areaId: seg[1]);
        case 'projects':
          return OrbitContext(projectId: seg[1]);
        case 'goals':
          return OrbitContext(goalId: seg[1]);
      }
    }
    return const OrbitContext();
  }
}

bool _fa(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'fa';

String _s(BuildContext context, String fa, String en) =>
    _fa(context) ? fa : en;

extension OrbitKindX on OrbitKind {
  IconData get icon => switch (this) {
        OrbitKind.task => Icons.check_circle_outline_rounded,
        OrbitKind.expense => Icons.arrow_upward_rounded,
        OrbitKind.income => Icons.arrow_downward_rounded,
        OrbitKind.note => Icons.sticky_note_2_outlined,
        OrbitKind.event => Icons.event_outlined,
        OrbitKind.project => Icons.account_tree_outlined,
        OrbitKind.goal => Icons.flag_outlined,
        OrbitKind.habit => Icons.loop_rounded,
        OrbitKind.person => Icons.person_outline_rounded,
        OrbitKind.area => Icons.dashboard_customize_outlined,
      };

  String label(BuildContext context) => switch (this) {
        OrbitKind.task => _s(context, 'کار', 'Task'),
        OrbitKind.expense => _s(context, 'هزینه', 'Expense'),
        OrbitKind.income => _s(context, 'درآمد', 'Income'),
        OrbitKind.note => _s(context, 'یادداشت', 'Note'),
        OrbitKind.event => _s(context, 'رویداد', 'Event'),
        OrbitKind.project => _s(context, 'پروژه', 'Project'),
        OrbitKind.goal => _s(context, 'هدف', 'Goal'),
        OrbitKind.habit => _s(context, 'عادت', 'Habit'),
        OrbitKind.person => _s(context, 'شخص', 'Person'),
        OrbitKind.area => _s(context, 'حوزه', 'Area'),
      };

  String get route => switch (this) {
        OrbitKind.task => '/planner/tasks',
        OrbitKind.expense || OrbitKind.income => '/finance',
        OrbitKind.note => '/notes',
        OrbitKind.event => '/planner/calendar',
        OrbitKind.project => '/projects',
        OrbitKind.goal => '/goals',
        OrbitKind.habit => '/habits',
        OrbitKind.person => '/people',
        OrbitKind.area => '/areas',
      };
}

/// Parse a Rial amount out of one line: fa/en digits, thousand
/// separators, تومان (×10), هزار/میلیون multipliers, k/m suffixes.
/// Returns (amountRial, remainingTitle) or null when no number exists.
(int, String)? parseOrbitAmount(String input) {
  var text = input;
  const faDigits = '۰۱۲۳۴۵۶۷۸۹';
  const arDigits = '٠١٢٣٤٥٦٧٨٩';
  for (var i = 0; i < 10; i++) {
    text = text.replaceAll(faDigits[i], '$i').replaceAll(arDigits[i], '$i');
  }
  final match = RegExp(r'(\d[\d,٬]*)\s*(تومان|هزار|میلیون|k|m)?',
          caseSensitive: false)
      .firstMatch(text);
  if (match == null) return null;
  final raw = match.group(1)!.replaceAll(RegExp(r'[,٬]'), '');
  var amount = int.tryParse(raw);
  if (amount == null || amount <= 0) return null;
  final unit = match.group(2)?.toLowerCase();
  amount = switch (unit) {
    'تومان' => amount * 10,
    'هزار' || 'k' => amount * 1000,
    'میلیون' || 'm' => amount * 1000000,
    _ => amount,
  };
  final title = (text.substring(0, match.start) + text.substring(match.end))
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return (amount, title);
}

Future<void> showOrbitComposer(
  BuildContext context,
  WidgetRef ref, {
  OrbitKind initialKind = OrbitKind.task,
  OrbitContext orbitContext = const OrbitContext(),
}) {
  final compact = Breakpoints.of(MediaQuery.sizeOf(context).width).isCompact;
  final body = _OrbitComposerBody(
    initialKind: initialKind,
    orbitContext: orbitContext,
  );
  if (compact) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: Container(
          decoration: BoxDecoration(
            color: ctx.colors.surfaceRaised,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: Elevation.level3,
          ),
          child: SafeArea(top: false, child: body),
        ),
      ),
    );
  }
  return showDialog<void>(
    context: context,
    barrierColor: context.colors.overlay,
    builder: (ctx) => Dialog(
      backgroundColor: ctx.colors.surfaceRaised,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(Space.xl),
      alignment: const Alignment(0, -0.55),
      shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: body,
      ),
    ),
  );
}

class _OrbitComposerBody extends ConsumerStatefulWidget {
  const _OrbitComposerBody({
    required this.initialKind,
    required this.orbitContext,
  });
  final OrbitKind initialKind;
  final OrbitContext orbitContext;

  @override
  ConsumerState<_OrbitComposerBody> createState() => _OrbitComposerBodyState();
}

class _OrbitComposerBodyState extends ConsumerState<_OrbitComposerBody> {
  final _controller = TextEditingController();
  late OrbitKind _kind = widget.initialKind;
  bool _kindTouched = false;
  bool _advanced = false;
  bool _saving = false;
  AppError? _error;
  TaskPriority _priority = TaskPriority.medium;
  bool _dueToday = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  (int, String)? get _parsed => parseOrbitAmount(_controller.text);

  void _onTextChanged(String value) {
    // A number in the line means money, unless the user already chose.
    if (!_kindTouched && _parsed != null && _kind == OrbitKind.task) {
      setState(() => _kind = OrbitKind.expense);
    } else {
      setState(() {});
    }
  }

  String get _title {
    if (_kind == OrbitKind.expense || _kind == OrbitKind.income) {
      return _parsed?.$2 ?? _controller.text.trim();
    }
    return _controller.text.trim();
  }

  Future<AppError?> _create() async {
    final ctx = widget.orbitContext;
    final title = _title;
    switch (_kind) {
      case OrbitKind.task:
        return ref.read(tasksControllerProvider.notifier).create(
              TaskDraft(
                title: title,
                priority: _priority,
                dueDate: _dueToday ? DateTime.now() : null,
                areaId: ctx.areaId,
                projectId: ctx.projectId,
                goalId: ctx.goalId,
              ),
            );
      case OrbitKind.note:
        final res = await ref
            .read(notesRepositoryProvider)
            .createNote(NoteDraft(title: title, areaId: ctx.areaId));
        if (res.errorOrNull == null) {
          await ref.read(notesControllerProvider.notifier).refresh();
        }
        return res.errorOrNull;
      case OrbitKind.event:
        final start = DateTime.now().add(const Duration(hours: 1));
        return saveCalendarEvent(
          ref,
          draft: CalendarEventDraft(
            title: title,
            start: start,
            end: start.add(const Duration(hours: 1)),
            areaId: ctx.areaId,
          ),
        );
      case OrbitKind.expense:
      case OrbitKind.income:
        final parsed = _parsed;
        if (parsed == null) {
          return const ValidationError(
            fieldErrors: {'amount': ['Amount required']},
          );
        }
        var accounts = ref.read(financeAccountsProvider).value ?? const [];
        if (accounts.isEmpty) {
          // One-tap cash account so money logging never dead-ends.
          final err = await saveAccount(
            ref,
            draft: AccountDraft(
              name: _s(context, 'نقدی', 'Cash'),
              accountType: FinanceAccountType.cash,
              areaId: ctx.areaId,
            ),
          );
          if (err != null) return err;
          accounts = await ref.read(financeAccountsProvider.future);
          if (accounts.isEmpty) {
            return const ValidationError(
              fieldErrors: {'account': ['No finance account']},
            );
          }
        }
        return saveTransaction(
          ref,
          TransactionDraft(
            type: _kind == OrbitKind.expense
                ? FinanceTransactionType.expense
                : FinanceTransactionType.income,
            accountId: accounts.first.id,
            amount: '${parsed.$1}',
            date: DateTime.now(),
            description: title,
            areaId: ctx.areaId,
            projectId: ctx.projectId,
            goalId: ctx.goalId,
          ),
        );
      case OrbitKind.project:
        return saveProject(
          ref,
          draft: ProjectDraft(
            title: title,
            status: ProjectStatus.inProgress,
            areaId: ctx.areaId,
          ),
        );
      case OrbitKind.goal:
        return saveGoal(
          ref,
          draft: GoalDraft(
            title: title,
            areaId: ctx.areaId,
            projectId: ctx.projectId,
          ),
        );
      case OrbitKind.habit:
        return saveHabit(
          ref,
          draft: HabitDraft(title: title, areaId: ctx.areaId),
        );
      case OrbitKind.person:
        final parts = title.split(RegExp(r'\s+'));
        return saveContact(
          ref,
          draft: ContactDraft(
            firstName: parts.first,
            lastName: parts.skip(1).join(' '),
            areaId: ctx.areaId,
          ),
        );
      case OrbitKind.area:
        final res = await ref
            .read(relationsRepositoryProvider)
            .createArea(Area(id: '', name: title));
        if (res.errorOrNull == null) ref.invalidate(areasProvider);
        return res.errorOrNull;
    }
  }

  Future<void> _submit() async {
    if (_title.isEmpty || _saving) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await _create();
    if (!mounted) return;
    if (error == null) {
      final kind = _kind;
      final title = _title;
      final route = kind.route;
      final messenger = ScaffoldMessenger.maybeOf(context);
      final router = GoRouter.maybeOf(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(
        SnackBar(
          content: Text(
            _fa(context)
                ? '${kind.label(context)} «$title» ساخته شد'
                : '${kind.label(context)} “$title” created',
          ),
          action: SnackBarAction(
            label: _s(context, 'مشاهده', 'View'),
            onPressed: () => router?.go(route),
          ),
        ),
      );
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
      debugPrint('orbit composer error: ${localizedErrorMessage(l10n, error)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final l10n = AppLocalizations.of(context);
    final parsed = _parsed;
    final showAmount =
        (_kind == OrbitKind.expense || _kind == OrbitKind.income) &&
            parsed != null;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter, control: true): _submit,
        const SingleActivator(LogicalKeyboardKey.enter, meta: true): _submit,
      },
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: c.accent,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.add_rounded, color: c.onAccent, size: 20),
                ),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _s(context, 'هر چیزی را همین‌جا بساز',
                            'Create anything, right here'),
                        style: t.sectionTitle,
                      ),
                      Text(
                        _s(context, 'یک خط بنویس، Enter بزن. تمام.',
                            'One line, Enter. Done.'),
                        style: t.caption,
                      ),
                    ],
                  ),
                ),
                AppIconButton(
                  icon: Icons.close_rounded,
                  tooltip: l10n.close,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
            const SizedBox(height: Space.md),
            Wrap(
              spacing: Space.xs,
              runSpacing: Space.xs,
              children: [
                for (final k in OrbitKind.values)
                  _KindPill(
                    kind: k,
                    selected: _kind == k,
                    onTap: () => setState(() {
                      _kind = k;
                      _kindTouched = true;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: Space.md),
            TextField(
              controller: _controller,
              autofocus: true,
              style: t.body.copyWith(fontSize: 17),
              decoration: InputDecoration(
                hintText: switch (_kind) {
                  OrbitKind.expense =>
                    _s(context, '۲۵۰هزار قهوه…', '250k coffee…'),
                  OrbitKind.income =>
                    _s(context, '۵میلیون حقوق…', '5m salary…'),
                  OrbitKind.task =>
                    _s(context, 'چه کاری باید انجام شود؟', 'What needs doing?'),
                  _ => _s(context, 'اسمش را بنویس…', 'Name it…'),
                },
                filled: true,
                fillColor: c.surface,
                border: OutlineInputBorder(
                  borderRadius: Radii.allMd,
                  borderSide: BorderSide(color: c.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: Radii.allMd,
                  borderSide: BorderSide(color: c.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: Radii.allMd,
                  borderSide: BorderSide(color: c.accent, width: 2),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              ),
              onChanged: _onTextChanged,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: Space.sm),
            Wrap(
              spacing: Space.xs,
              runSpacing: Space.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _ParseChip(
                  icon: _kind.icon,
                  label: _kind.label(context),
                  strong: true,
                ),
                if (showAmount)
                  _ParseChip(
                    icon: Icons.payments_outlined,
                    label: _fa(context)
                        ? '${_grouped(parsed.$1)} ریال'
                        : '${_grouped(parsed.$1)} IRR',
                    strong: true,
                  ),
                if (!widget.orbitContext.isEmpty)
                  _ParseChip(
                    icon: Icons.place_outlined,
                    label: widget.orbitContext.label ??
                        _s(context, 'در همین اتاق', 'In this room'),
                  ),
                if (_kind == OrbitKind.task && _dueToday)
                  _ParseChip(
                    icon: Icons.today_outlined,
                    label: _s(context, 'امروز', 'Today'),
                  ),
                TextButton.icon(
                  onPressed: () => setState(() => _advanced = !_advanced),
                  icon: Icon(
                    _advanced
                        ? Icons.expand_less_rounded
                        : Icons.tune_rounded,
                    size: 16,
                  ),
                  label: Text(_s(context, 'بیشتر', 'More')),
                ),
              ],
            ),
            if (_advanced) ...[
              const SizedBox(height: Space.sm),
              Wrap(
                spacing: Space.xs,
                runSpacing: Space.xs,
                children: [
                  if (_kind == OrbitKind.task) ...[
                    _ParseChip(
                      icon: Icons.today_outlined,
                      label: _dueToday
                          ? _s(context, 'سررسید: امروز', 'Due: today')
                          : _s(context, 'بدون سررسید', 'No due date'),
                      onTap: () => setState(() => _dueToday = !_dueToday),
                    ),
                    for (final p in TaskPriority.values)
                      _ParseChip(
                        icon: Icons.flag_outlined,
                        label: p.wire,
                        strong: _priority == p,
                        onTap: () => setState(() => _priority = p),
                      ),
                  ],
                  _ParseChip(
                    icon: Icons.open_in_new_rounded,
                    label: _s(context, 'فرم کامل در بخش خودش',
                        'Full form in its section'),
                    onTap: () {
                      final route = _kind.route;
                      Navigator.of(context).pop();
                      context.go(route);
                    },
                  ),
                ],
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: Space.sm),
              Text(
                localizedErrorMessage(l10n, _error!),
                style: t.caption.copyWith(color: c.error),
              ),
            ],
            const SizedBox(height: Space.lg),
            Row(
              children: [
                Text(
                  _s(context, 'Enter = ساخت · Esc = بستن',
                      'Enter = create · Esc = close'),
                  style: t.caption,
                ),
                const Spacer(),
                AppButton(
                  label: l10n.cancel,
                  variant: AppButtonVariant.ghost,
                  onPressed:
                      _saving ? null : () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(width: Space.sm),
                AppButton(
                  label: _s(context, 'بساز', 'Create'),
                  icon: Icons.add_rounded,
                  loading: _saving,
                  onPressed: _saving ? null : _submit,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _grouped(int v) {
    final s = '$v';
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('٬');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}

class _KindPill extends StatelessWidget {
  const _KindPill({
    required this.kind,
    required this.selected,
    required this.onTap,
  });
  final OrbitKind kind;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return Semantics(
      button: true,
      selected: selected,
      label: kind.label(context),
      child: Material(
        color: selected ? c.accent : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.allFull,
          side: BorderSide(color: selected ? c.accent : c.border),
        ),
        child: InkWell(
          borderRadius: Radii.allFull,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(kind.icon,
                    size: 16, color: selected ? c.onAccent : c.textSecondary),
                const SizedBox(width: 6),
                Text(
                  kind.label(context),
                  style: t.label.copyWith(
                    color: selected ? c.onAccent : c.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ParseChip extends StatelessWidget {
  const _ParseChip({
    required this.icon,
    required this.label,
    this.strong = false,
    this.onTap,
  });
  final IconData icon;
  final String label;
  final bool strong;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final chip = Container(
      constraints: const BoxConstraints(minHeight: 32),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: strong ? c.accentSubtle : c.surface,
        borderRadius: Radii.allFull,
        border: Border.all(color: strong ? c.accent : c.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: strong ? c.accentText : c.textTertiary),
          const SizedBox(width: 5),
          Text(
            label,
            style: t.caption.copyWith(
              color: strong ? c.accentText : c.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return chip;
    return InkWell(borderRadius: Radii.allFull, onTap: onTap, child: chip);
  }
}
