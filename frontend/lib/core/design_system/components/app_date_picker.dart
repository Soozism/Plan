import 'package:material_ui/material_ui.dart';

import '../../utils/jalali.dart';
import '../tokens.dart';
import '../typography.dart';
import 'buttons.dart';

/// Jalali (Shamsi) date picker, in every UI locale.
///
/// Saturday-first month grid with Persian month/weekday names; digits
/// follow the UI locale (Persian in `fa`, ASCII otherwise). The
/// returned [DateTime] is Gregorian, so callers and the backend API
/// never see Jalali dates.
Future<DateTime?> showAppDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  return showDialog<DateTime>(
    context: context,
    builder: (ctx) => _JalaliDatePickerDialog(
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      locale: locale,
    ),
  );
}

class _JalaliDatePickerDialog extends StatefulWidget {
  const _JalaliDatePickerDialog({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    required this.locale,
  });

  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final String locale;

  @override
  State<_JalaliDatePickerDialog> createState() =>
      _JalaliDatePickerDialogState();
}

class _JalaliDatePickerDialogState extends State<_JalaliDatePickerDialog> {
  late JalaliDate _selected;
  late JalaliDate _visibleMonth; // day is always 1

  @override
  void initState() {
    super.initState();
    var initial = widget.initialDate;
    if (initial.isBefore(widget.firstDate)) initial = widget.firstDate;
    if (initial.isAfter(widget.lastDate)) initial = widget.lastDate;
    _selected = JalaliDate.fromDateTime(initial);
    _visibleMonth = JalaliDate(_selected.year, _selected.month, 1);
  }

  JalaliDate get _firstMonth {
    final j = JalaliDate.fromDateTime(widget.firstDate);
    return JalaliDate(j.year, j.month, 1);
  }

  JalaliDate get _lastMonth {
    final j = JalaliDate.fromDateTime(widget.lastDate);
    return JalaliDate(j.year, j.month, 1);
  }

  bool _monthBefore(JalaliDate a, JalaliDate b) =>
      a.year < b.year || (a.year == b.year && a.month < b.month);

  void _shiftMonths(int months) {
    final next = _visibleMonth.addMonths(months);
    if (_monthBefore(next, _firstMonth) || _monthBefore(_lastMonth, next)) {
      return;
    }
    setState(() => _visibleMonth = next);
  }

  bool _isSelectable(JalaliDate date) {
    final gregorian = date.toDateTime();
    final first = DateTime(
        widget.firstDate.year, widget.firstDate.month, widget.firstDate.day);
    final last = DateTime(
        widget.lastDate.year, widget.lastDate.month, widget.lastDate.day);
    return !gregorian.isBefore(first) && !gregorian.isAfter(last);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final material = MaterialLocalizations.of(context);
    final monthLength = _visibleMonth.monthLength;
    final leading = _visibleMonth.saturdayFirstColumn;
    final canGoBack = _monthBefore(_firstMonth, _visibleMonth);
    final canGoForward = _monthBefore(_visibleMonth, _lastMonth);
    final today = JalaliDate.fromDateTime(DateTime.now());

    return Dialog(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: Radii.allLg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.all(Space.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  // "Previous" points towards the start of the reading
                  // direction: right in RTL (fa), left in LTR (en).
                  AppIconButton(
                    icon: Directionality.of(context) == TextDirection.rtl
                        ? Icons.keyboard_double_arrow_right_rounded
                        : Icons.keyboard_double_arrow_left_rounded,
                    tooltip: material.previousMonthTooltip,
                    onPressed: canGoBack ? () => _shiftMonths(-12) : null,
                  ),
                  AppIconButton(
                    icon: Directionality.of(context) == TextDirection.rtl
                        ? Icons.chevron_right_rounded
                        : Icons.chevron_left_rounded,
                    tooltip: material.previousMonthTooltip,
                    onPressed: canGoBack ? () => _shiftMonths(-1) : null,
                  ),
                  Expanded(
                    child: Text(
                      formatAppMonthYear(
                          _visibleMonth.toDateTime(), widget.locale),
                      style: t.sectionTitle.copyWith(color: c.textPrimary),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  AppIconButton(
                    icon: Directionality.of(context) == TextDirection.rtl
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    tooltip: material.nextMonthTooltip,
                    onPressed: canGoForward ? () => _shiftMonths(1) : null,
                  ),
                  AppIconButton(
                    icon: Directionality.of(context) == TextDirection.rtl
                        ? Icons.keyboard_double_arrow_left_rounded
                        : Icons.keyboard_double_arrow_right_rounded,
                    tooltip: material.nextMonthTooltip,
                    onPressed: canGoForward ? () => _shiftMonths(12) : null,
                  ),
                ],
              ),
              const SizedBox(height: Space.sm),
              Row(
                children: [
                  for (final label in jalaliWeekdayShortFa)
                    Expanded(
                      child: Text(
                        label,
                        style: t.caption.copyWith(color: c.textTertiary),
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Space.xs),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 2,
                  crossAxisSpacing: 2,
                ),
                itemCount: 42,
                itemBuilder: (context, index) {
                  final day = index - leading + 1;
                  if (day < 1 || day > monthLength) {
                    return const SizedBox.shrink();
                  }
                  final date =
                      JalaliDate(_visibleMonth.year, _visibleMonth.month, day);
                  final selectable = _isSelectable(date);
                  final selected = date == _selected;
                  final isToday = date == today;
                  return Material(
                    color: selected ? c.accent : isToday ? c.threadSubtle : Colors.transparent,
                    borderRadius: Radii.allSm,
                    child: InkWell(
                      borderRadius: Radii.allSm,
                      onTap: selectable
                          ? () => setState(() => _selected = date)
                          : null,
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: Radii.allSm,
                          border: Border.all(
                            color: isToday && !selected
                                ? c.threadBright
                                : Colors.transparent,
                            width: isToday && !selected ? 1.6 : 1,
                          ),
                        ),
                        child: Text(
                          formatAppCount(day, widget.locale),
                          style: t.body.copyWith(
                            color: !selectable
                                ? c.textTertiary
                                : selected
                                    ? c.onAccent
                                    : isToday ? c.thread : c.textPrimary,
                            fontWeight: selected || isToday
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: Space.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  AppButton(
                    label: material.cancelButtonLabel,
                    variant: AppButtonVariant.ghost,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: Space.sm),
                  AppButton(
                    label: material.okButtonLabel,
                    onPressed: () =>
                        Navigator.of(context).pop(_selected.toDateTime()),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
