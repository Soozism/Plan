import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/fields.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_copy.dart';
import '../../boards/presentation/habits_phase2.dart';
import '../domain/calendar_event.dart';
import '../domain/time_block.dart';
import 'calendar_controller.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/design_system/components/app_date_picker.dart';
import '../../relations/domain/relations.dart';
import '../../relations/presentation/area_widgets.dart';
import '../../relations/presentation/entity_picker.dart';

enum _CalView { day, week, month }

class CalendarPage extends ConsumerStatefulWidget {
  const CalendarPage({super.key});
  @override
  ConsumerState<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends ConsumerState<CalendarPage> {
  _CalView _view = _CalView.week;
  String? _areaId;
  late DateTime _anchor;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _anchor = DateTime(now.year, now.month, now.day);
  }

  // Always Jalali: Jalali month and Saturday-first week, every locale.
  CalendarRange _rangeFor(String locale) {
    switch (_view) {
      case _CalView.day:
        final start = DateTime(_anchor.year, _anchor.month, _anchor.day);
        return CalendarRange(
          start: start,
          end: start.add(const Duration(days: 1)),
        );
      case _CalView.week:
        final s = startOfAppWeek(_anchor, locale);
        return CalendarRange(start: s, end: s.add(const Duration(days: 7)));
      case _CalView.month:
        final (first, next) = appMonthRange(_anchor, locale);
        return CalendarRange(start: first, end: next);
    }
  }

  void _shift(int dir, String locale) {
    setState(() {
      switch (_view) {
        case _CalView.day:
          _anchor = _anchor.add(Duration(days: dir));
        case _CalView.week:
          _anchor = _anchor.add(Duration(days: 7 * dir));
        case _CalView.month:
          _anchor = addAppMonths(_anchor, dir, locale);
      }
    });
  }

  void _goToday() {
    final now = DateTime.now();
    setState(() => _anchor = DateTime(now.year, now.month, now.day));
  }

  String _label(String locale) {
    final r = _rangeFor(locale);
    switch (_view) {
      case _CalView.day:
        return formatAppFullDate(_anchor, locale);
      case _CalView.week:
        final end = r.end.subtract(const Duration(days: 1));
        return '${formatAppMonthDay(r.start, locale)} – ${formatAppDate(end, locale)}';
      case _CalView.month:
        return formatAppMonthYear(_anchor, locale);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final range = _rangeFor(locale).withArea(_areaId);
    final data = ref.watch(calendarDataProvider(range));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: l10n.navCalendar,
          subtitle: _label(locale),
          actions: [
            AppButton(
              label: l10n.p3Hourly,
              icon: Icons.schedule_rounded,
              variant: AppButtonVariant.secondary,
              onPressed: () => context.go('/planner/hourly'),
            ),
            const SizedBox(width: Space.sm),
            AppButton(
              label: l10n.calendarNewEvent,
              icon: Icons.add_rounded,
              onPressed: () => _showEventEditor(context, ref, range: range),
            ),
            const SizedBox(width: Space.sm),
            AppButton(
              label: l10n.calendarNewBlock,
              variant: AppButtonVariant.secondary,
              icon: Icons.timelapse_rounded,
              onPressed: () => _showBlockEditor(context, ref, range: range),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        AreaFilterChips(
          selectedAreaId: _areaId,
          onChanged: (areaId) => setState(() => _areaId = areaId),
        ),
        const SizedBox(height: Space.md),
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _ViewToggle(
              value: _view,
              onChanged: (v) => setState(() => _view = v),
              l10n: l10n,
            ),
            const SizedBox(width: Space.sm),
            AppIconButton(
              icon: Icons.chevron_left_rounded,
              tooltip: l10n.calendarPrev,
              onPressed: () => _shift(-1, locale),
            ),
            AppButton(
              label: l10n.calendarToday,
              variant: AppButtonVariant.ghost,
              onPressed: _goToday,
            ),
            AppIconButton(
              icon: Icons.chevron_right_rounded,
              tooltip: l10n.calendarNext,
              onPressed: () => _shift(1, locale),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        const HabitsTodayCard(),
        const SizedBox(height: Space.md),
        Expanded(
          child: AsyncRegion<CalendarData>(
            value: data,
            loading: const Padding(
              padding: EdgeInsets.all(Space.lg),
              child: SkeletonRows(rows: 8),
            ),
            onRetry: () => ref.invalidate(calendarDataProvider(range)),
            builder: (d) => _CalendarBody(
              view: _view,
              range: range,
              data: d,
              locale: locale,
              l10n: l10n,
              onEditEvent: (e) =>
                  _showEventEditor(context, ref, range: range, event: e),
              onEditBlock: (b) =>
                  _showBlockEditor(context, ref, range: range, block: b),
              onDeleteEvent: (e) => _confirmDeleteEvent(context, ref, range, e),
              onDeleteBlock: (b) => _confirmDeleteBlock(context, ref, range, b),
            ),
          ),
        ),
      ],
    );
  }
}

class _ViewToggle extends StatelessWidget {
  const _ViewToggle({
    required this.value,
    required this.onChanged,
    required this.l10n,
  });
  final _CalView value;
  final ValueChanged<_CalView> onChanged;
  final AppLocalizations l10n;
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final opts = [
      (_CalView.day, l10n.calendarDay),
      (_CalView.week, l10n.calendarWeek),
      (_CalView.month, l10n.calendarMonth),
    ];
    return Container(
      height: Space.controlHeight,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: c.surfaceSunken,
        borderRadius: Radii.allMd,
        border: Border.all(color: c.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (v, label) in opts)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: Material(
                color: value == v ? c.surface : Colors.transparent,
                borderRadius: Radii.allSm,
                child: InkWell(
                  borderRadius: Radii.allSm,
                  onTap: () => onChanged(v),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Text(
                      label,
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

class _CalendarBody extends StatelessWidget {
  const _CalendarBody({
    required this.view,
    required this.range,
    required this.data,
    required this.locale,
    required this.l10n,
    required this.onEditEvent,
    required this.onEditBlock,
    required this.onDeleteEvent,
    required this.onDeleteBlock,
  });
  final _CalView view;
  final CalendarRange range;
  final CalendarData data;
  final String locale;
  final AppLocalizations l10n;
  final void Function(CalendarEvent) onEditEvent;
  final void Function(TimeBlock) onEditBlock;
  final void Function(CalendarEvent) onDeleteEvent;
  final void Function(TimeBlock) onDeleteBlock;

  @override
  Widget build(BuildContext context) {
    if (view == _CalView.month) {
      return _MonthView(
        range: range,
        data: data,
        locale: locale,
        l10n: l10n,
        onEditEvent: onEditEvent,
        onEditBlock: onEditBlock,
        onDeleteEvent: onDeleteEvent,
        onDeleteBlock: onDeleteBlock,
      );
    }
    final days = _daysInRange(range);
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 720;
        if (narrow || view == _CalView.day) {
          return ListView(
            children: [
              for (final day in days)
                _DaySection(
                  day: day,
                  data: data,
                  locale: locale,
                  l10n: l10n,
                  onEditEvent: onEditEvent,
                  onEditBlock: onEditBlock,
                  onDeleteEvent: onDeleteEvent,
                  onDeleteBlock: onDeleteBlock,
                ),
              const SizedBox(height: Space.lg),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final day in days)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: _DaySection(
                    day: day,
                    data: data,
                    locale: locale,
                    l10n: l10n,
                    compact: true,
                    onEditEvent: onEditEvent,
                    onEditBlock: onEditBlock,
                    onDeleteEvent: onDeleteEvent,
                    onDeleteBlock: onDeleteBlock,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  List<DateTime> _daysInRange(CalendarRange r) {
    final out = <DateTime>[];
    for (var d = r.start;
        d.isBefore(r.end);
        d = d.add(const Duration(days: 1))) {
      out.add(d);
    }
    return out;
  }
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

class _DaySection extends StatelessWidget {
  const _DaySection({
    required this.day,
    required this.data,
    required this.locale,
    required this.l10n,
    required this.onEditEvent,
    required this.onEditBlock,
    required this.onDeleteEvent,
    required this.onDeleteBlock,
    this.compact = false,
  });
  final DateTime day;
  final CalendarData data;
  final String locale;
  final AppLocalizations l10n;
  final bool compact;
  final void Function(CalendarEvent) onEditEvent;
  final void Function(TimeBlock) onEditBlock;
  final void Function(CalendarEvent) onDeleteEvent;
  final void Function(TimeBlock) onDeleteBlock;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final now = DateTime.now();
    final isToday = _sameDay(day, now);
    final events = data.events
        .where((e) => e.start != null && _sameDay(e.start!.toLocal(), day))
        .toList();
    final blocks = data.timeBlocks
        .where((b) => b.start != null && _sameDay(b.start!.toLocal(), day))
        .toList();
    final empty = events.isEmpty && blocks.isEmpty;
    return Container(
      margin: const EdgeInsets.only(bottom: Space.sm),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: Radii.allMd,
        border: Border.all(color: isToday ? c.threadBright : c.border, width: isToday ? 1.6 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.sm,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: isToday ? c.threadSubtle : c.canvas,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(6),
              ),
            ),
            child: Text(
              formatAppDayHeader(day, locale, compact: compact),
              style: t.label.copyWith(
                color: isToday ? c.thread : c.textSecondary,
                fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (empty)
            Padding(
              padding: const EdgeInsets.all(Space.sm),
              child: Text(
                l10n.calendarNoItems,
                style: t.caption.copyWith(color: c.textTertiary),
              ),
            ),
          for (final ev in events)
            _EventTile(
              event: ev,
              locale: locale,
              l10n: l10n,
              onTap: () => onEditEvent(ev),
              onDelete: () => onDeleteEvent(ev),
            ),
          for (final b in blocks)
            _BlockTile(
              block: b,
              locale: locale,
              l10n: l10n,
              onTap: () => onEditBlock(b),
              onDelete: () => onDeleteBlock(b),
            ),
        ],
      ),
    );
  }
}

class _EventTile extends StatelessWidget {
  const _EventTile({
    required this.event,
    required this.locale,
    required this.l10n,
    required this.onTap,
    required this.onDelete,
  });
  final CalendarEvent event;
  final String locale;
  final AppLocalizations l10n;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final time = event.allDay
        ? l10n.calendarAllDay
        : (event.start == null
            ? ''
            : formatAppTime(event.start!.toLocal(), locale));
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 6),
        child: Row(
          children: [
            Container(
              width: 3,
              height: 28,
              decoration: BoxDecoration(
                color: c.accent,
                borderRadius: Radii.allSm,
              ),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    style: t.label.copyWith(color: c.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '$time · ${_eventTypeLabel(l10n, event.eventType)}',
                    style: t.caption.copyWith(color: c.textTertiary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.delete_outline_rounded,
                size: 16,
                color: c.textTertiary,
              ),
              tooltip: l10n.delete,
              onPressed: onDelete,
                          ),
          ],
        ),
      ),
    );
  }
}

class _BlockTile extends StatelessWidget {
  const _BlockTile({
    required this.block,
    required this.locale,
    required this.l10n,
    required this.onTap,
    required this.onDelete,
  });
  final TimeBlock block;
  final String locale;
  final AppLocalizations l10n;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final start = block.start == null
        ? ''
        : formatAppTime(block.start!.toLocal(), locale);
    final end =
        block.end == null ? '' : formatAppTime(block.end!.toLocal(), locale);
    final label = block.taskTitle ?? l10n.calendarTimeBlock;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 6),
        child: Row(
          children: [
            Container(
              width: 3,
              height: 28,
              decoration: BoxDecoration(
                color: c.warning,
                borderRadius: Radii.allSm,
              ),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: t.label.copyWith(color: c.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '$start–$end · ${l10n.calendarTimeBlock}${block.isCompleted ? ' · ${l10n.calendarCompleted}' : ''}',
                    style: t.caption.copyWith(color: c.textTertiary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.delete_outline_rounded,
                size: 16,
                color: c.textTertiary,
              ),
              tooltip: l10n.delete,
              onPressed: onDelete,
                          ),
          ],
        ),
      ),
    );
  }
}

class _MonthView extends StatelessWidget {
  const _MonthView({
    required this.range,
    required this.data,
    required this.locale,
    required this.l10n,
    required this.onEditEvent,
    required this.onEditBlock,
    required this.onDeleteEvent,
    required this.onDeleteBlock,
  });
  final CalendarRange range;
  final CalendarData data;
  final String locale;
  final AppLocalizations l10n;
  final void Function(CalendarEvent) onEditEvent;
  final void Function(TimeBlock) onEditBlock;
  final void Function(CalendarEvent) onDeleteEvent;
  final void Function(TimeBlock) onDeleteBlock;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final first = range.start;
    final leading = appWeekColumn(first, locale); // Saturday = 0
    final totalDays = range.end.difference(range.start).inDays;
    final cells = leading + totalDays;
    final rows = (cells / 7).ceil();
    final today = DateTime.now();
    return LayoutBuilder(
      builder: (context, constraints) {
        final cellW = (constraints.maxWidth - 6 * 4) / 7;
        final cellH = (constraints.maxHeight - 24 - (rows - 1) * 4) / rows;
        final aspect =
            (cellW > 0 && cellH > 0) ? (cellW / cellH).clamp(0.7, 1.6) : 1.0;
        return Column(
          children: [
            Row(
              children: [
                for (final label in appWeekdayHeaderLabels(locale))
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        label,
                        style: t.caption.copyWith(color: c.textTertiary),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            Expanded(
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  crossAxisSpacing: 4,
                  mainAxisSpacing: 4,
                  childAspectRatio: aspect,
                ),
                itemCount: rows * 7,
                itemBuilder: (context, index) {
                  final dayNum = index - leading + 1;
                  if (dayNum < 1 || dayNum > totalDays) {
                    return Container(
                      decoration: BoxDecoration(
                        color: c.surfaceSunken.withValues(alpha: 0.4),
                        borderRadius: Radii.allSm,
                      ),
                    );
                  }
                  // A Jalali month spans two Gregorian months; let DateTime
                  // normalize the overflowing day-of-month.
                  final day = DateTime(
                    first.year,
                    first.month,
                    first.day + dayNum - 1,
                  );
                  final isToday = _sameDay(day, today);
                  final evCount = data.events
                      .where(
                        (e) =>
                            e.start != null &&
                            _sameDay(e.start!.toLocal(), day),
                      )
                      .length;
                  final blCount = data.timeBlocks
                      .where(
                        (b) =>
                            b.start != null &&
                            _sameDay(b.start!.toLocal(), day),
                      )
                      .length;
                  return Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: Radii.allSm,
                      border: Border.all(color: isToday ? c.threadBright : c.border, width: isToday ? 1.6 : 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formatAppDayNumber(day, locale),
                          style: t.label.copyWith(
                            color: isToday ? c.thread : c.textPrimary,
                            fontWeight:
                                isToday ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        if (evCount > 0)
                          Text(
                            '${formatAppCount(evCount, locale)} ${l10n.calendarEvents}',
                            style: t.caption.copyWith(
                              color: c.accent,
                              fontSize: 10,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        if (blCount > 0)
                          Text(
                            '${formatAppCount(blCount, locale)} ${l10n.calendarBlocks}',
                            style: t.caption.copyWith(
                              color: c.warning,
                              fontSize: 10,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

String _eventTypeLabel(AppLocalizations l10n, CalendarEventType t) {
  switch (t) {
    case CalendarEventType.personal:
      return l10n.eventTypePersonal;
    case CalendarEventType.work:
      return l10n.eventTypeWork;
    case CalendarEventType.meeting:
      return l10n.eventTypeMeeting;
    case CalendarEventType.deadline:
      return l10n.eventTypeDeadline;
    case CalendarEventType.reminder:
      return l10n.eventTypeReminder;
    case CalendarEventType.blocked:
      return l10n.eventTypeBlocked;
    case CalendarEventType.other:
      return l10n.eventTypeOther;
  }
}

Future<void> _confirmDeleteEvent(
  BuildContext context,
  WidgetRef ref,
  CalendarRange range,
  CalendarEvent event,
) async {
  final l10n = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: ctx.colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
      title: Text(l10n.calendarDeleteEventTitle, style: ctx.type.sectionTitle),
      content: Text(
        l10n.calendarDeleteEventBody(event.title),
        style: ctx.type.bodySecondary,
      ),
      actions: [
        AppButton(
          label: l10n.cancel,
          variant: AppButtonVariant.ghost,
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
        AppButton(
          label: l10n.delete,
          variant: AppButtonVariant.danger,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;
  final err = await removeCalendarEvent(ref, event.id);
  if (!context.mounted) return;
  final msg = err == null
      ? l10n.calendarEventDeleted
      : localizedErrorMessage(l10n, err);
  ScaffoldMessenger.maybeOf(context)
      ?.showSnackBar(SnackBar(content: Text(msg)));
  if (err == null) ref.invalidate(calendarDataProvider(range));
}

Future<void> _confirmDeleteBlock(
  BuildContext context,
  WidgetRef ref,
  CalendarRange range,
  TimeBlock block,
) async {
  final l10n = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: ctx.colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
      title: Text(l10n.calendarDeleteBlockTitle, style: ctx.type.sectionTitle),
      content: Text(
        l10n.calendarDeleteBlockBody(block.taskTitle ?? l10n.calendarTimeBlock),
        style: ctx.type.bodySecondary,
      ),
      actions: [
        AppButton(
          label: l10n.cancel,
          variant: AppButtonVariant.ghost,
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
        AppButton(
          label: l10n.delete,
          variant: AppButtonVariant.danger,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;
  final err = await removeTimeBlock(ref, block.id);
  if (!context.mounted) return;
  final msg = err == null
      ? l10n.calendarBlockDeleted
      : localizedErrorMessage(l10n, err);
  ScaffoldMessenger.maybeOf(context)
      ?.showSnackBar(SnackBar(content: Text(msg)));
  if (err == null) ref.invalidate(calendarDataProvider(range));
}

Future<void> _showEventEditor(
  BuildContext context,
  WidgetRef ref, {
  required CalendarRange range,
  CalendarEvent? event,
}) {
  final compact = Breakpoints.of(MediaQuery.sizeOf(context).width).isCompact;
  final body = _EventEditor(event: event, range: range);
  if (compact) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: Container(
          decoration: BoxDecoration(
            color: ctx.colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(child: body),
          ),
        ),
      ),
    );
  }
  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: ctx.colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(child: body),
      ),
    ),
  );
}

Future<void> _showBlockEditor(
  BuildContext context,
  WidgetRef ref, {
  required CalendarRange range,
  TimeBlock? block,
}) {
  final compact = Breakpoints.of(MediaQuery.sizeOf(context).width).isCompact;
  final body = _BlockEditor(block: block, range: range);
  if (compact) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: Container(
          decoration: BoxDecoration(
            color: ctx.colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(child: body),
          ),
        ),
      ),
    );
  }
  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: ctx.colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(child: body),
      ),
    ),
  );
}

class _EventEditor extends ConsumerStatefulWidget {
  const _EventEditor({this.event, required this.range});
  final CalendarEvent? event;
  final CalendarRange range;
  @override
  ConsumerState<_EventEditor> createState() => _EventEditorState();
}

class _EventEditorState extends ConsumerState<_EventEditor> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _location;
  late CalendarEventType _type;
  late bool _allDay;
  List<EntityRef> _people = const [];
  EntityRef? _task;
  EntityRef? _habit;
  String? _areaId;
  String? _areaName;
  String? _areaColor;
  DateTime? _start;
  DateTime? _end;
  bool _saving = false;
  AppError? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.event;
    _title = TextEditingController(text: e?.title ?? '');
    _description = TextEditingController(text: e?.description ?? '');
    _location = TextEditingController(text: e?.location ?? '');
    _type = e?.eventType ?? CalendarEventType.personal;
    _allDay = e?.allDay ?? false;
    _people = [
      for (final id in e?.contactIds ?? const <String>[])
        EntityRef(type: EntityTypes.contact, id: id, title: ''),
    ];
    _task = e?.taskId == null
        ? null
        : EntityRef(
            type: EntityTypes.task,
            id: e!.taskId!,
            title: e.taskTitle ?? '',
          );
    _habit = e?.habitId == null
        ? null
        : EntityRef(
            type: EntityTypes.habit,
            id: e!.habitId!,
            title: e.habitTitle ?? '',
          );
    _areaId = e?.areaId;
    _areaName = e?.areaName;
    _areaColor = e?.areaColor;
    final base = widget.range.start;
    _start =
        e?.start?.toLocal() ?? DateTime(base.year, base.month, base.day, 9, 0);
    _end = e?.end?.toLocal() ?? (_start!.add(const Duration(hours: 1)));
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime(bool isStart) async {
    final initial = (isStart ? _start : _end) ?? DateTime.now();
    final date = await showAppDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (date == null || !mounted) return;
    TimeOfDay tod = TimeOfDay.fromDateTime(initial);
    if (!_allDay) {
      final picked = await showTimePicker(context: context, initialTime: tod);
      if (picked == null || !mounted) return;
      tod = picked;
    } else {
      tod = isStart
          ? const TimeOfDay(hour: 0, minute: 0)
          : const TimeOfDay(hour: 23, minute: 59);
    }
    final dt = DateTime(date.year, date.month, date.day, tod.hour, tod.minute);
    setState(() {
      if (isStart) {
        _start = dt;
      } else {
        _end = dt;
      }
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_title.text.trim().isEmpty) {
      setState(
        () => _error = const ValidationError(
          fieldErrors: {
            'title': ['Title is required'],
          },
        ),
      );
      return;
    }
    if (_start == null || _end == null || !_end!.isAfter(_start!)) {
      setState(
        () => _error = ValidationError(
          fieldErrors: {
            'end': [l10n.calendarEndAfterStart],
          },
        ),
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final draft = CalendarEventDraft(
      title: _title.text,
      description: _description.text,
      eventType: _type,
      start: _start,
      end: _end,
      allDay: _allDay,
      location: _location.text,
      status: widget.event?.status ?? CalendarEventStatus.confirmed,
      taskId: _task?.id,
      contactIds: _people.map((e) => e.id).toList(),
      habitId: _habit?.id,
      areaId: _areaId,
    );
    final err = await saveCalendarEvent(
      ref,
      id: widget.event?.id,
      draft: draft,
    );
    if (!mounted) return;
    if (err == null) {
      Navigator.of(context).pop();
      ref.invalidate(calendarDataProvider(widget.range));
    } else {
      setState(() {
        _saving = false;
        _error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final isEdit = widget.event != null;
    String fmt(DateTime? d) =>
        d == null ? l10n.calendarPickTime : formatAppDateTime(d, locale);
    return Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                isEdit ? l10n.calendarEditEvent : l10n.calendarNewEvent,
                style: t.sectionTitle,
              ),
              const Spacer(),
              AppIconButton(
                icon: Icons.close_rounded,
                tooltip: l10n.close,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          if (_error != null) ...[
            AppNotice(
              message: localizedErrorMessage(l10n, _error!),
              tone: BadgeTone.error,
            ),
            const SizedBox(height: Space.md),
          ],
          AppTextField(
            label: l10n.calendarEventTitle,
            controller: _title,
            autofocus: !isEdit,
          ),
          const SizedBox(height: Space.md),
          AppTextField(
            label: l10n.calendarDescription,
            controller: _description,
            maxLines: 2,
          ),
          const SizedBox(height: Space.md),
          AppTextField(label: l10n.calendarLocation, controller: _location),
          const SizedBox(height: Space.md),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.calendarEventType, style: t.label),
                    const SizedBox(height: Space.xs),
                    DropdownButtonFormField<CalendarEventType>(
                      initialValue: _type,
                      isDense: true,
                      dropdownColor: c.surfaceRaised,
                      style: t.body.copyWith(color: c.textPrimary),
                      items: [
                        for (final v in CalendarEventType.values)
                          DropdownMenuItem(
                            value: v,
                            child: Text(_eventTypeLabel(l10n, v)),
                          ),
                      ],
                      onChanged: (v) => setState(() => _type = v ?? _type),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: Row(
                  children: [
                    Checkbox(
                      value: _allDay,
                      onChanged: (v) => setState(() => _allDay = v ?? false),
                    ),
                    Flexible(child: Text(l10n.calendarAllDay, style: t.body)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          Row(
            children: [
              Expanded(
                child: _DateTimePick(
                  label: l10n.calendarStart,
                  value: fmt(_start),
                  onTap: () => _pickDateTime(true),
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: _DateTimePick(
                  label: l10n.calendarEnd,
                  value: fmt(_end),
                  onTap: () => _pickDateTime(false),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          EntityMultiRefField(
            label: l10n.formPeopleLabel,
            types: const [EntityTypes.contact],
            values: _people,
            onChanged: (values) => setState(() => _people = values),
          ),
          const SizedBox(height: Space.md),
          EntityRefField(
            label: l10n.formTaskLabel,
            types: const [EntityTypes.task],
            value: _task,
            onChanged: (value) => setState(() => _task = value),
          ),
          const SizedBox(height: Space.md),
          EntityRefField(
            label: l10n.formHabitLabel,
            types: const [EntityTypes.habit],
            value: _habit,
            onChanged: (value) => setState(() => _habit = value),
          ),
          const SizedBox(height: Space.md),
          AreaSelectorField(
            areaId: _areaId,
            areaName: _areaName,
            areaColor: _areaColor,
            onChanged: (area) => setState(() {
              _areaId = area?.id;
              _areaName = area?.name;
              _areaColor = area?.color;
            }),
          ),
          const SizedBox(height: Space.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              AppButton(
                label: l10n.cancel,
                variant: AppButtonVariant.ghost,
                onPressed:
                    _saving ? null : () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(width: Space.sm),
              AppButton(
                label: isEdit ? l10n.save : l10n.calendarCreate,
                loading: _saving,
                onPressed: _saving ? null : _save,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DateTimePick extends StatelessWidget {
  const _DateTimePick({
    required this.label,
    required this.value,
    required this.onTap,
  });
  final String label;
  final String value;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: t.label),
        const SizedBox(height: Space.labelGap),
        OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, Space.controlHeight),
            foregroundColor: c.textPrimary,
            side: BorderSide(color: c.borderStrong),
            shape: const RoundedRectangleBorder(borderRadius: Radii.allSm),
            alignment: AlignmentDirectional.centerStart,
          ),
          child: Text(value, overflow: TextOverflow.ellipsis, style: t.body),
        ),
      ],
    );
  }
}

class _BlockEditor extends ConsumerStatefulWidget {
  const _BlockEditor({this.block, required this.range});
  final TimeBlock? block;
  final CalendarRange range;
  @override
  ConsumerState<_BlockEditor> createState() => _BlockEditorState();
}

class _BlockEditorState extends ConsumerState<_BlockEditor> {
  late final TextEditingController _taskId;
  DateTime? _start;
  DateTime? _end;
  bool _completed = false;
  bool _saving = false;
  AppError? _error;

  @override
  void initState() {
    super.initState();
    final b = widget.block;
    _taskId = TextEditingController(text: b?.taskId ?? '');
    final base = widget.range.start;
    _start =
        b?.start?.toLocal() ?? DateTime(base.year, base.month, base.day, 10, 0);
    _end = b?.end?.toLocal() ?? (_start!.add(const Duration(hours: 1)));
    _completed = b?.isCompleted ?? false;
  }

  @override
  void dispose() {
    _taskId.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime(bool isStart) async {
    final initial = (isStart ? _start : _end) ?? DateTime.now();
    final date = await showAppDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (date == null || !mounted) return;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (picked == null || !mounted) return;
    final dt = DateTime(
      date.year,
      date.month,
      date.day,
      picked.hour,
      picked.minute,
    );
    setState(() {
      if (isStart) {
        _start = dt;
      } else {
        _end = dt;
      }
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_start == null || _end == null || !_end!.isAfter(_start!)) {
      setState(
        () => _error = ValidationError(
          fieldErrors: {
            'end': [l10n.calendarEndAfterStart],
          },
        ),
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final taskId = _taskId.text.trim().isEmpty ? null : _taskId.text.trim();
    final draft = TimeBlockDraft(
      taskId: taskId,
      start: _start,
      end: _end,
      isCompleted: _completed,
      isCancelled: widget.block?.isCancelled ?? false,
    );
    final err = await saveTimeBlock(ref, id: widget.block?.id, draft: draft);
    if (!mounted) return;
    if (err == null) {
      Navigator.of(context).pop();
      ref.invalidate(calendarDataProvider(widget.range));
    } else {
      setState(() {
        _saving = false;
        _error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final isEdit = widget.block != null;
    String fmt(DateTime? d) =>
        d == null ? l10n.calendarPickTime : formatAppDateTime(d, locale);
    return Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                isEdit ? l10n.calendarEditBlock : l10n.calendarNewBlock,
                style: t.sectionTitle,
              ),
              const Spacer(),
              AppIconButton(
                icon: Icons.close_rounded,
                tooltip: l10n.close,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          if (_error != null) ...[
            AppNotice(
              message: localizedErrorMessage(l10n, _error!),
              tone: BadgeTone.error,
            ),
            const SizedBox(height: Space.md),
          ],
          AppTextField(
            label: l10n.calendarTaskId,
            controller: _taskId,
            hint: l10n.calendarTaskIdHint,
          ),
          const SizedBox(height: Space.md),
          Row(
            children: [
              Expanded(
                child: _DateTimePick(
                  label: l10n.calendarStart,
                  value: fmt(_start),
                  onTap: () => _pickDateTime(true),
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: _DateTimePick(
                  label: l10n.calendarEnd,
                  value: fmt(_end),
                  onTap: () => _pickDateTime(false),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.sm),
          Row(
            children: [
              Checkbox(
                value: _completed,
                onChanged: (v) => setState(() => _completed = v ?? false),
              ),
              Flexible(child: Text(l10n.calendarCompleted, style: t.body)),
            ],
          ),
          const SizedBox(height: Space.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              AppButton(
                label: l10n.cancel,
                variant: AppButtonVariant.ghost,
                onPressed:
                    _saving ? null : () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(width: Space.sm),
              AppButton(
                label: isEdit ? l10n.save : l10n.calendarCreate,
                loading: _saving,
                onPressed: _saving ? null : _save,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
