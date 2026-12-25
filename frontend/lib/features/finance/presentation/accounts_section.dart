import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/async_region.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/fields.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_copy.dart';
import '../domain/finance.dart';
import 'finance_controller.dart';
import 'finance_labels.dart';
import 'finance_sheet.dart';
import '../../../core/utils/money.dart';
import '../../relations/presentation/entity_picker.dart';

class FinanceAccountsSection extends ConsumerWidget {
  const FinanceAccountsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final accounts = ref.watch(financeAccountsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: AppButton(
            label: l10n.financeNewAccount,
            icon: Icons.add_rounded,
            variant: AppButtonVariant.secondary,
            onPressed: () => showAccountEditor(context, ref),
          ),
        ),
        const SizedBox(height: Space.md),
        Expanded(
          child: AppPanel(
            flush: true,
            child: AsyncRegion<List<FinanceAccount>>(
              value: accounts,
              loading: const Padding(
                  padding: EdgeInsets.all(Space.lg),
                  child: SkeletonRows(rows: 5)),
              isEmpty: (items) => items.isEmpty,
              empty: EmptyState(
                title: l10n.financeNoAccounts,
                body: l10n.financeNoAccountsBody,
                icon: Icons.account_balance_wallet_outlined,
                action: AppButton(
                  label: l10n.financeNewAccount,
                  icon: Icons.add_rounded,
                  onPressed: () => showAccountEditor(context, ref),
                ),
              ),
              onRetry: () => ref.invalidate(financeAccountsProvider),
              builder: (items) => RefreshIndicator(
                onRefresh: () => ref.refresh(financeAccountsProvider.future),
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: items.length,
                  separatorBuilder: (ctx, _) =>
                      Divider(height: 1, color: ctx.colors.divider),
                  itemBuilder: (ctx, i) => _AccountRow(
                    account: items[i],
                    onEdit: () =>
                        showAccountEditor(context, ref, account: items[i]),
                    onDelete: () => _deleteAccount(context, ref, items[i]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _deleteAccount(
      BuildContext context, WidgetRef ref, FinanceAccount account) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirmFinanceAction(
      context,
      title: l10n.financeDeleteAccountTitle,
      body: l10n.financeDeleteAccountBody(account.name),
      confirmLabel: l10n.delete,
    );
    if (!ok || !context.mounted) return;
    final error = await deleteAccount(ref, account.id);
    if (!context.mounted) return;
    showFinanceSnack(
        context,
        error == null
            ? l10n.financeAccountDeleted
            : localizedErrorMessage(l10n, error));
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow(
      {required this.account, required this.onEdit, required this.onDelete});

  final FinanceAccount account;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final a = account;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final showFunctional = a.functionalCurrencyCode != a.currencyCode &&
        a.functionalBalance != null;
    final details = [
      if (a.institution.isNotEmpty) a.institution,
      if (a.description.isNotEmpty) a.description
    ].join(' · ');

    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.name,
                    style: t.heading,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: Space.xs),
                Wrap(
                  spacing: Space.xs,
                  runSpacing: Space.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AppBadge(
                        label: financeAccountTypeLabel(l10n, a.accountType),
                        tone: BadgeTone.accent),
                    AppBadge(
                        label: currencyLabel(a.currencyCode, locale),
                        tone: BadgeTone.neutral),
                    if (!a.isActive)
                      AppBadge(
                          label: l10n.financeInactive, tone: BadgeTone.warning),
                  ],
                ),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: Space.xs),
                  Text(details,
                      style: t.caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                ],
              ],
            ),
          ),
          const SizedBox(width: Space.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 170),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatMoney(a.currentBalance, a.currencyCode, locale,
                      unknown: l10n.financeUnknown),
                  style: t.heading,
                  textAlign: TextAlign.end,
                ),
                if (showFunctional)
                  Text(
                    '${l10n.financeFunctionalBalance}: ${formatMoney(a.functionalBalance, a.functionalCurrencyCode, locale, unknown: l10n.financeUnknown)}',
                    style: t.caption,
                    textAlign: TextAlign.end,
                  ),
                PopupMenuButton<String>(
                  tooltip: l10n.financeActions,
                  color: c.surfaceRaised,
                  surfaceTintColor: Colors.transparent,
                  position: PopupMenuPosition.under,
                  padding: EdgeInsets.zero,
                  icon: Icon(Icons.more_horiz_rounded,
                      size: 18, color: c.textTertiary),
                  onSelected: (v) {
                    if (v == 'edit') onEdit();
                    if (v == 'delete') onDelete();
                  },
                  itemBuilder: (ctx) => [
                    PopupMenuItem(
                      value: 'edit',
                      height: 36,
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined,
                              size: 15, color: c.textSecondary),
                          const SizedBox(width: Space.sm),
                          Text(l10n.financeEditAccount, style: t.body),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      height: 36,
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline_rounded,
                              size: 15, color: c.error),
                          const SizedBox(width: Space.sm),
                          Text(l10n.delete,
                              style: t.body.copyWith(color: c.error)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showAccountEditor(BuildContext context, WidgetRef ref,
    {FinanceAccount? account, String? initialAreaId}) {
  return showFinanceEditor(
      context, _AccountEditor(account: account, initialAreaId: initialAreaId));
}

class _AccountEditor extends ConsumerStatefulWidget {
  const _AccountEditor({this.account, this.initialAreaId});

  final FinanceAccount? account;
  final String? initialAreaId;

  @override
  ConsumerState<_AccountEditor> createState() => _AccountEditorState();
}

class _AccountEditorState extends ConsumerState<_AccountEditor> {
  late final TextEditingController _name;
  late final TextEditingController _currency;
  late final TextEditingController _initialBalance;
  late final TextEditingController _institution;
  late final TextEditingController _description;
  late FinanceAccountType _type;
  String? _areaId;
  String? _areaName;
  String? _areaColor;
  bool _saving = false;
  AppError? _error;

  @override
  void initState() {
    super.initState();
    final a = widget.account;
    _name = TextEditingController(text: a?.name ?? '');
    _currency =
        TextEditingController(text: a?.currencyCode ?? defaultCurrencyCode);
    _initialBalance = TextEditingController(text: '0');
    _institution = TextEditingController(text: a?.institution ?? '');
    _description = TextEditingController(text: a?.description ?? '');
    _type = a?.accountType ?? FinanceAccountType.checking;
    _areaId = a?.areaId ?? widget.initialAreaId;
    _areaName = a?.areaName;
    _areaColor = a?.areaColor;
  }

  @override
  void dispose() {
    _name.dispose();
    _currency.dispose();
    _initialBalance.dispose();
    _institution.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_name.text.trim().isEmpty) {
      setState(() => _error = ValidationError(fieldErrors: {
            'name': [l10n.financeNameRequired]
          }));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final existing = widget.account;
    final error = await saveAccount(
      ref,
      existing: existing,
      draft: AccountDraft(
        name: _name.text,
        accountType: _type,
        currencyCode: existing?.currencyCode ?? _currency.text,
        initialBalance: _initialBalance.text,
        institution: _institution.text,
        accountNumber: existing?.accountNumber ?? '',
        description: _description.text,
        areaId: _areaId,
      ),
    );
    if (!mounted) return;
    if (error == null) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(
        SnackBar(
            content: Text(existing == null
                ? l10n.financeAccountCreated
                : l10n.financeAccountSaved)),
      );
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isEdit = widget.account != null;
    final nameError = _error is ValidationError
        ? (_error as ValidationError).fieldErrors['name']?.first
        : null;

    return Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FinanceEditorHeader(
              title: isEdit ? l10n.financeEditAccount : l10n.financeNewAccount),
          const SizedBox(height: Space.md),
          if (_error != null) ...[
            AppNotice(
                message: localizedErrorMessage(l10n, _error!),
                tone: BadgeTone.error),
            const SizedBox(height: Space.md),
          ],
          AppTextField(
            label: l10n.financeAccountName,
            controller: _name,
            autofocus: !isEdit,
            errorText: nameError,
          ),
          const SizedBox(height: Space.md),
          FinanceDropdown<FinanceAccountType>(
            label: l10n.financeAccountType,
            value: _type,
            items: [
              for (final type in FinanceAccountType.values)
                DropdownMenuItem(
                    value: type,
                    child: Text(financeAccountTypeLabel(l10n, type))),
            ],
            onChanged: (v) => setState(() => _type = v ?? _type),
          ),
          const SizedBox(height: Space.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AppCurrencyField(
                  label: l10n.financeCurrencyCode,
                  value: _currency.text,
                  enabled: !isEdit,
                  onChanged: (code) => setState(() => _currency.text = code),
                ),
              ),
              if (!isEdit) ...[
                const SizedBox(width: Space.md),
                Expanded(
                  child: AppTextField(
                    label: l10n.financeInitialBalance,
                    controller: _initialBalance,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: Space.md),
          AppTextField(
              label: l10n.financeInstitution, controller: _institution),
          const SizedBox(height: Space.md),
          AppTextField(
              label: l10n.financeDescription,
              controller: _description,
              maxLines: 2),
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
                label: isEdit ? l10n.save : l10n.financeNewAccount,
                loading: _saving,
                onPressed: _saving ? null : _save,
              ),
            ],
          ),
          const SizedBox(height: Space.xs),
        ],
      ),
    );
  }
}
