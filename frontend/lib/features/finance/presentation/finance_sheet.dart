import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/design_system/components/app_date_picker.dart';

/// Desktop: centered dialog; compact: bottom sheet. Matches the project editor.
Future<void> showFinanceEditor(BuildContext context, Widget child) {
  final compact = Breakpoints.of(MediaQuery.sizeOf(context).width).isCompact;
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
          child:
              SafeArea(top: false, child: SingleChildScrollView(child: child)),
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
        child: SingleChildScrollView(child: child),
      ),
    ),
  );
}

Future<bool> confirmFinanceAction(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
  bool danger = true,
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
            onPressed: () => Navigator.of(ctx).pop(false)),
        AppButton(
          label: confirmLabel,
          variant: danger ? AppButtonVariant.danger : AppButtonVariant.primary,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
      ],
    ),
  );
  return ok ?? false;
}

void showFinanceSnack(BuildContext context, String message) {
  ScaffoldMessenger.maybeOf(context)
      ?.showSnackBar(SnackBar(content: Text(message)));
}

/// Editor header with title and close button.
class FinanceEditorHeader extends StatelessWidget {
  const FinanceEditorHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(child: Text(title, style: context.type.sectionTitle)),
        AppIconButton(
          icon: Icons.close_rounded,
          tooltip: l10n.close,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ],
    );
  }
}

class FinanceChoiceChip extends StatelessWidget {
  const FinanceChoiceChip(
      {super.key,
      required this.label,
      required this.selected,
      required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    return Material(
      color: selected ? c.accentSubtle : c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: Radii.allSm,
        side: BorderSide(color: selected ? c.accent : c.borderStrong),
      ),
      child: InkWell(
        borderRadius: Radii.allSm,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          child: Text(label,
              style: t.label
                  .copyWith(color: selected ? c.accentText : c.textSecondary)),
        ),
      ),
    );
  }
}

class FinanceDropdown<T> extends StatelessWidget {
  const FinanceDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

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
        DropdownButtonFormField<T>(
          initialValue: value,
          isDense: true,
          isExpanded: true,
          dropdownColor: c.surfaceRaised,
          style: t.body.copyWith(color: c.textPrimary),
          items: items,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class FinanceDateField extends StatelessWidget {
  const FinanceDateField(
      {super.key,
      required this.label,
      required this.value,
      required this.onPick});

  final String label;
  final DateTime? value;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final c = context.colors;
    final t = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: t.label.copyWith(color: c.textSecondary)),
        const SizedBox(height: Space.labelGap),
        OutlinedButton.icon(
          onPressed: onPick,
          icon: const Icon(Icons.calendar_today_rounded, size: 14),
          label: Text(
            value == null ? l10n.financeUnknown : formatAppDate(value!, locale),
            overflow: TextOverflow.ellipsis,
          ),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, Space.controlHeight),
            foregroundColor: c.textPrimary,
            side: BorderSide(color: c.borderStrong),
            shape: const RoundedRectangleBorder(borderRadius: Radii.allSm),
            textStyle: t.body,
          ),
        ),
      ],
    );
  }
}

Future<DateTime?> pickFinanceDate(BuildContext context, DateTime initial) {
  final now = DateTime.now();
  return showAppDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(now.year - 5),
    lastDate: DateTime(now.year + 10),
  );
}
