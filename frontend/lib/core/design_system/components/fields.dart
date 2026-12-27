import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../utils/jalali.dart' show isFaLocale;
import '../../utils/money.dart';
import '../tokens.dart';
import '../typography.dart';

/// Labelled text input. Label above, helper/error below, no floating label.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.focusNode,
    this.hint,
    this.helper,
    this.errorText,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.prefixIcon,
    this.suffix,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.autofocus = false,
    this.maxLines = 1,
    this.inputFormatters,
    this.validator,
  });

  final String label;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hint;
  final String? helper;
  final String? errorText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final IconData? prefixIcon;
  final Widget? suffix;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final bool autofocus;
  final int maxLines;
  final List<TextInputFormatter>? inputFormatters;
  final FormFieldValidator<String>? validator;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final label = widget.label;
    final hint = widget.hint;
    final helper = widget.helper;
    final errorText = widget.errorText;
    final prefixIcon = widget.prefixIcon;
    // Password fields get a show/hide eye unless caller gave a suffix.
    final suffix = widget.suffix ??
        (widget.obscureText
            ? IconButton(
                tooltip: isFaLocale(
                        Localizations.localeOf(context).toLanguageTag())
                    ? (_revealed ? 'پنهان کردن رمز' : 'نمایش رمز')
                    : (_revealed ? 'Hide password' : 'Show password'),
                icon: Icon(
                  _revealed
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  size: 18,
                  color: c.textTertiary,
                ),
                onPressed: widget.enabled
                    ? () => setState(() => _revealed = !_revealed)
                    : null,
                style: IconButton.styleFrom(
                  minimumSize: const Size(40, 40),
                  padding: EdgeInsets.zero,
                  tapTargetSize: MaterialTapTargetSize.padded,
                ),
              )
            : null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
            label: label,
            child: ExcludeSemantics(
                child: Text(label,
                    style: t.label.copyWith(color: c.textSecondary)))),
        const SizedBox(height: Space.labelGap),
        TextFormField(
          controller: widget.controller,
          focusNode: widget.focusNode,
          obscureText: widget.obscureText && !_revealed,
          enabled: widget.enabled,
          autofocus: widget.autofocus,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          autofillHints: widget.autofillHints,
          maxLines: widget.maxLines,
          inputFormatters: widget.inputFormatters,
          validator: widget.validator,
          onChanged: widget.onChanged,
          onFieldSubmitted: widget.onSubmitted,
          style: t.body.copyWith(color: c.textPrimary),
          cursorColor: c.accent,
          cursorWidth: 1.5,
          decoration: InputDecoration(
            hintText: hint,
            errorText: errorText,
            prefixIcon: prefixIcon == null
                ? null
                : Padding(
                    padding:
                        const EdgeInsetsDirectional.only(start: 10, end: 6),
                    child: Icon(prefixIcon, size: 16, color: c.textTertiary),
                  ),
            prefixIconConstraints:
                const BoxConstraints(minWidth: 0, minHeight: 0),
            suffixIcon: suffix,
            suffixIconConstraints:
                const BoxConstraints(minWidth: 0, minHeight: 0),
          ),
        ),
        if (helper != null && errorText == null) ...[
          const SizedBox(height: Space.xs),
          Text(helper, style: t.caption),
        ],
      ],
    );
  }
}

/// Search input with clear affordance. Debouncing belongs to the caller.
class AppSearchField extends StatefulWidget {
  const AppSearchField({
    super.key,
    required this.controller,
    this.hint,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.focusNode,
    this.trailingHint,
  });

  final TextEditingController controller;
  final String? hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final FocusNode? focusNode;
  final String? trailingHint;

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onText);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onText);
    super.dispose();
  }

  void _onText() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final hasText = widget.controller.text.isNotEmpty;
    return TextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      style: t.body.copyWith(color: c.textPrimary),
      cursorColor: c.accent,
      decoration: InputDecoration(
        hintText: widget.hint,
        prefixIcon: Padding(
          padding: const EdgeInsetsDirectional.only(start: 10, end: 6),
          child: Icon(Icons.search_rounded, size: 16, color: c.textTertiary),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        suffixIcon: hasText
            ? Padding(
                padding: const EdgeInsetsDirectional.only(end: 4),
                child: IconButton(
                  tooltip:
                      MaterialLocalizations.of(context).deleteButtonTooltip,
                  icon: Icon(Icons.close_rounded,
                      size: 16, color: c.textTertiary),
                  onPressed: () {
                    widget.controller.clear();
                    widget.onChanged?.call('');
                  },
                  style: IconButton.styleFrom(
                    minimumSize: const Size(40, 40),
                    padding: EdgeInsets.zero,
                    tapTargetSize: MaterialTapTargetSize.padded,
                  ),
                ),
              )
            : widget.trailingHint == null
                ? null
                : Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: _Keycap(label: widget.trailingHint!),
                  ),
        suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
      ),
    );
  }
}

class _Keycap extends StatelessWidget {
  const _Keycap({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: c.surfaceSunken,
        borderRadius: const BorderRadius.all(Radius.circular(4)),
        border: Border.all(color: c.border),
      ),
      child: Text(label,
          style: context.type.caption.copyWith(fontSize: 11, height: 1)),
    );
  }
}

/// Currency picker: IRR (ریال) first and default, other supported
/// codes after it. A current value outside the supported list is kept
/// as an extra option so existing multi-currency records never lose
/// their code.
class AppCurrencyField extends StatelessWidget {
  const AppCurrencyField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final String label;

  /// ISO currency code, e.g. `IRR`.
  final String value;
  final ValueChanged<String> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final current = normalizeCurrencyCode(value);
    final codes = [
      if (!supportedCurrencyCodes.contains(current)) current,
      ...supportedCurrencyCodes,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: t.label.copyWith(color: c.textSecondary)),
        const SizedBox(height: Space.labelGap),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          constraints: const BoxConstraints(minHeight: Space.controlHeight),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: Radii.allSm,
            border: Border.all(color: c.borderStrong),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: current,
              isExpanded: true,
              isDense: true,
              dropdownColor: c.surfaceRaised,
              icon: Icon(Icons.keyboard_arrow_down_rounded,
                  size: 18, color: c.textTertiary),
              style: t.body.copyWith(color: c.textPrimary),
              items: [
                for (final code in codes)
                  DropdownMenuItem<String>(
                    value: code,
                    child: Text(
                      code == defaultCurrencyCode && isFaLocale(locale)
                          ? '$code · ریال'
                          : code,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: enabled
                  ? (code) {
                      if (code != null) onChanged(code);
                    }
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}
