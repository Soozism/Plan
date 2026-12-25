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
import 'finance_widgets.dart';
import '../../../core/utils/money.dart';
import '../../relations/domain/relations.dart';
import '../../relations/presentation/entity_picker.dart';

class FinanceTransactionsSection extends ConsumerStatefulWidget {
  const FinanceTransactionsSection({super.key});

  @override
  ConsumerState<FinanceTransactionsSection> createState() =>
      _FinanceTransactionsSectionState();
}

class _FinanceTransactionsSectionState
    extends ConsumerState<FinanceTransactionsSection> {
  FinanceTransactionType? _type;
  String? _accountId;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final filter = ref.read(transactionsControllerProvider.notifier).filter;
      _type = filter.transactionType;
      _accountId = filter.accountId;
      _initialized = true;
    }
  }

  void _applyFilter() {
    ref.read(transactionsControllerProvider.notifier).applyFilter(
          TransactionFilter(accountId: _accountId, transactionType: _type),
        );
  }

  Future<void> _delete(FinanceTransaction tx) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirmFinanceAction(
      context,
      title: l10n.financeDeleteTransactionTitle,
      body: l10n.financeDeleteTransactionBody,
      confirmLabel: l10n.delete,
    );
    if (!ok || !mounted) return;
    final error = await deleteTransaction(ref, tx.id);
    if (!mounted) return;
    showFinanceSnack(
      context,
      error == null
          ? l10n.financeTransactionDeleted
          : localizedErrorMessage(l10n, error),
    );
  }

  Future<void> _toggleReconciled(FinanceTransaction tx) async {
    final l10n = AppLocalizations.of(context);
    final error = await setTransactionReconciled(
      ref,
      tx.id,
      reconciled: !tx.isReconciled,
    );
    if (!mounted) return;
    final message = error == null
        ? (tx.isReconciled
            ? l10n.financeTransactionUnreconciled
            : l10n.financeTransactionReconciled)
        : localizedErrorMessage(l10n, error);
    showFinanceSnack(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final transactions = ref.watch(transactionsControllerProvider);
    final accounts =
        ref.watch(financeAccountsProvider).value ?? const <FinanceAccount>[];
    String? filterAccount;
    if (_accountId != null) {
      for (final a in accounts) {
        if (a.id == _accountId) {
          filterAccount = a.name;
          break;
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AppButton(
              label: l10n.financeAddTransaction,
              icon: Icons.add_rounded,
              onPressed: () => showTransactionEditor(context, ref),
            ),
            PopupMenuButton<String>(
              tooltip: l10n.financeTransactionType,
              color: c.surfaceRaised,
              surfaceTintColor: Colors.transparent,
              position: PopupMenuPosition.under,
              onSelected: (v) {
                setState(() {
                  _type =
                      v == 'all' ? null : FinanceTransactionType.fromWire(v);
                });
                _applyFilter();
              },
              itemBuilder: (ctx) => [
                for (final (value, label) in <(String, String)>[
                  ('all', l10n.financeAllTypes),
                  (FinanceTransactionType.income.wire, l10n.financeTypeIncome),
                  (
                    FinanceTransactionType.expense.wire,
                    l10n.financeTypeExpense,
                  ),
                  (
                    FinanceTransactionType.transfer.wire,
                    l10n.financeTypeTransfer,
                  ),
                ])
                  PopupMenuItem(
                    value: value,
                    height: 36,
                    child: Row(
                      children: [
                        Icon(
                          (_type == null && value == 'all') ||
                                  _type?.wire == value
                              ? Icons.check_rounded
                              : Icons.label_outline_rounded,
                          size: 15,
                          color: c.textSecondary,
                        ),
                        const SizedBox(width: Space.sm),
                        Text(label, style: t.body),
                      ],
                    ),
                  ),
              ],
              child: _FilterBox(
                icon: Icons.swap_vert_rounded,
                label: _type == null
                    ? l10n.financeAllTypes
                    : financeTransactionTypeLabel(l10n, _type!),
              ),
            ),
            PopupMenuButton<String>(
              tooltip: l10n.financeAccount,
              color: c.surfaceRaised,
              surfaceTintColor: Colors.transparent,
              position: PopupMenuPosition.under,
              onSelected: (v) {
                setState(() => _accountId = v == 'all' ? null : v);
                _applyFilter();
              },
              itemBuilder: (ctx) => [
                for (final (value, label) in <(String, String)>[
                  ('all', l10n.financeAllAccounts),
                  for (final a in accounts) (a.id, a.name),
                ])
                  PopupMenuItem(
                    value: value,
                    height: 36,
                    child: Row(
                      children: [
                        Icon(
                          (_accountId == null && value == 'all') ||
                                  _accountId == value
                              ? Icons.check_rounded
                              : Icons.account_balance_wallet_outlined,
                          size: 15,
                          color: c.textSecondary,
                        ),
                        const SizedBox(width: Space.sm),
                        Flexible(
                          child: Text(
                            label,
                            style: t.body,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              child: _FilterBox(
                icon: Icons.account_balance_wallet_outlined,
                label: filterAccount ?? l10n.financeAllAccounts,
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        Expanded(
          child: AppPanel(
            flush: true,
            child: AsyncRegion<List<FinanceTransaction>>(
              value: transactions,
              loading: const Padding(
                padding: EdgeInsets.all(Space.lg),
                child: SkeletonRows(rows: 6),
              ),
              isEmpty: (items) => items.isEmpty,
              empty: EmptyState(
                title: l10n.financeNoTransactions,
                body: l10n.financeNoTransactionsBody,
                icon: Icons.receipt_long_outlined,
                action: AppButton(
                  label: l10n.financeAddTransaction,
                  icon: Icons.add_rounded,
                  onPressed: () => showTransactionEditor(context, ref),
                ),
              ),
              onRetry: () =>
                  ref.read(transactionsControllerProvider.notifier).refresh(),
              builder: (items) => RefreshIndicator(
                onRefresh: () =>
                    ref.read(transactionsControllerProvider.notifier).refresh(),
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: items.length,
                  separatorBuilder: (ctx, _) =>
                      Divider(height: 1, color: ctx.colors.divider),
                  itemBuilder: (ctx, i) => FinanceTransactionTile(
                    transaction: items[i],
                    onDelete: () => _delete(items[i]),
                    onToggleReconciled: () => _toggleReconciled(items[i]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FilterBox extends StatelessWidget {
  const _FilterBox({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: Space.controlHeight,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: Radii.allMd,
        border: Border.all(color: c.borderStrong),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: c.textSecondary),
          const SizedBox(width: Space.xs),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 140),
            child: Text(
              label,
              style: context.type.bodySecondary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showTransactionEditor(
  BuildContext context,
  WidgetRef ref, {
  FinanceTransactionType? initialType,
  String? initialAreaId,
  EntityRef? initialProject,
  EntityRef? initialGoal,
  EntityRef? initialPerson,
}) {
  return showFinanceEditor(
    context,
    _TransactionEditor(
      initialType: initialType,
      initialAreaId: initialAreaId,
      initialProject: initialProject,
      initialGoal: initialGoal,
      initialPerson: initialPerson,
    ),
  );
}

class _TransactionEditor extends ConsumerStatefulWidget {
  const _TransactionEditor({
    this.initialType,
    this.initialAreaId,
    this.initialProject,
    this.initialGoal,
    this.initialPerson,
  });

  final FinanceTransactionType? initialType;
  final String? initialAreaId;
  final EntityRef? initialProject;
  final EntityRef? initialGoal;
  final EntityRef? initialPerson;

  @override
  ConsumerState<_TransactionEditor> createState() => _TransactionEditorState();
}

class _TransactionEditorState extends ConsumerState<_TransactionEditor> {
  FinanceTransactionType _type = FinanceTransactionType.income;
  String? _accountId;
  String? _toAccountId;
  String _categoryId = '';
  String _payeeId = '';
  late final TextEditingController _amount;
  late final TextEditingController _currency;
  late final TextEditingController _fee;
  late final TextEditingController _description;
  DateTime _date = DateTime.now();
  EntityRef? _project;
  EntityRef? _goal;
  EntityRef? _person;
  String? _areaId;
  bool _saving = false;
  AppError? _error;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType ?? FinanceTransactionType.income;
    _areaId = widget.initialAreaId;
    _project = widget.initialProject;
    _goal = widget.initialGoal;
    _person = widget.initialPerson;
    _amount = TextEditingController();
    _currency = TextEditingController(text: defaultCurrencyCode);
    _fee = TextEditingController();
    _description = TextEditingController();
  }

  @override
  void dispose() {
    _amount.dispose();
    _currency.dispose();
    _fee.dispose();
    _description.dispose();
    super.dispose();
  }

  void _onAccountChanged(String? id, List<FinanceAccount> accounts) {
    final matches = accounts.where((a) => a.id == id).toList();
    setState(() {
      _accountId = id;
      if (matches.isNotEmpty) _currency.text = matches.first.currencyCode;
    });
  }

  Future<void> _pickDate() async {
    final picked = await pickFinanceDate(context, _date);
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_accountId == null) {
      setState(
        () => _error = ValidationError(
          fieldErrors: {
            'account_id': [l10n.financeAccountRequired],
          },
        ),
      );
      return;
    }
    if (_type == FinanceTransactionType.transfer && _toAccountId == null) {
      setState(
        () => _error = ValidationError(
          fieldErrors: {
            'to_account_id': [l10n.financeToAccountRequired],
          },
        ),
      );
      return;
    }
    if (_amount.text.trim().isEmpty) {
      setState(
        () => _error = ValidationError(
          fieldErrors: {
            'amount': [l10n.financeAmountRequired],
          },
        ),
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final isTransfer = _type == FinanceTransactionType.transfer;
    final error = await saveTransaction(
      ref,
      TransactionDraft(
        type: _type,
        accountId: _accountId!,
        toAccountId: isTransfer ? _toAccountId : null,
        amount: _amount.text,
        currencyCode: _currency.text.trim().isEmpty
            ? defaultCurrencyCode
            : _currency.text,
        date: _date,
        categoryId: isTransfer || _categoryId.isEmpty ? null : _categoryId,
        payeeId: isTransfer || _payeeId.isEmpty ? null : _payeeId,
        description: _description.text,
        fee: isTransfer ? _fee.text : '',
        projectId: isTransfer ? null : _project?.id,
        goalId: isTransfer ? null : _goal?.id,
        contactId: isTransfer ? null : _person?.id,
        areaId: _areaId,
      ),
    );
    if (!mounted) return;
    if (error == null) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(
        SnackBar(content: Text(l10n.financeTransactionCreated)),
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
    final c = context.colors;
    final t = context.type;
    final accounts =
        ref.watch(financeAccountsProvider).value ?? const <FinanceAccount>[];
    final categories =
        ref.watch(financeCategoriesProvider).value ?? const <FinanceCategory>[];
    final payees =
        ref.watch(financePayeesProvider).value ?? const <FinancePayee>[];
    final isTransfer = _type == FinanceTransactionType.transfer;
    final relevantCategories = categories
        .where((cat) => cat.isActive && cat.categoryType == _type)
        .toList(growable: false);
    final fieldErrors = _error is ValidationError
        ? (_error as ValidationError).fieldErrors
        : const <String, List<String>>{};
    final accountValue =
        accounts.any((a) => a.id == _accountId) ? _accountId : null;
    final toAccountValue =
        accounts.any((a) => a.id == _toAccountId) ? _toAccountId : null;
    final categoryValue = relevantCategories.any((cat) => cat.id == _categoryId)
        ? _categoryId
        : '';
    final payeeValue = payees.any((p) => p.id == _payeeId) ? _payeeId : '';

    return Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FinanceEditorHeader(title: l10n.financeAddTransaction),
          const SizedBox(height: Space.md),
          if (_error != null) ...[
            AppNotice(
              message: localizedErrorMessage(l10n, _error!),
              tone: BadgeTone.error,
            ),
            const SizedBox(height: Space.md),
          ],
          Wrap(
            spacing: Space.xs,
            runSpacing: Space.xs,
            children: [
              for (final type in const [
                FinanceTransactionType.income,
                FinanceTransactionType.expense,
                FinanceTransactionType.transfer,
              ])
                FinanceChoiceChip(
                  label: financeTransactionTypeLabel(l10n, type),
                  selected: _type == type,
                  onTap: () => setState(() {
                    _type = type;
                    _categoryId = '';
                    _error = null;
                  }),
                ),
            ],
          ),
          const SizedBox(height: Space.md),
          FinanceDropdown<String>(
            label: isTransfer ? l10n.financeFromAccount : l10n.financeAccount,
            value: accountValue,
            items: [
              for (final a in accounts)
                DropdownMenuItem(value: a.id, child: Text(a.name)),
            ],
            onChanged: (v) => _onAccountChanged(v, accounts),
          ),
          if (fieldErrors['account_id'] != null) ...[
            const SizedBox(height: Space.xs),
            Text(
              fieldErrors['account_id']!.first,
              style: t.caption.copyWith(color: c.error),
            ),
          ],
          if (isTransfer) ...[
            const SizedBox(height: Space.md),
            FinanceDropdown<String>(
              label: l10n.financeToAccount,
              value: toAccountValue,
              items: [
                for (final a in accounts)
                  DropdownMenuItem(value: a.id, child: Text(a.name)),
              ],
              onChanged: (v) => setState(() => _toAccountId = v),
            ),
            if (fieldErrors['to_account_id'] != null) ...[
              const SizedBox(height: Space.xs),
              Text(
                fieldErrors['to_account_id']!.first,
                style: t.caption.copyWith(color: c.error),
              ),
            ],
          ],
          const SizedBox(height: Space.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AppTextField(
                  label: l10n.financeAmount,
                  controller: _amount,
                  errorText: fieldErrors['amount']?.first,
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: AppCurrencyField(
                  label: l10n.financeCurrencyCode,
                  value: _currency.text,
                  onChanged: (code) => setState(() => _currency.text = code),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          FinanceDateField(
            label: l10n.financeDate,
            value: _date,
            onPick: _pickDate,
          ),
          if (!isTransfer) ...[
            const SizedBox(height: Space.md),
            FinanceDropdown<String>(
              label: l10n.financeCategory,
              value: categoryValue,
              items: [
                DropdownMenuItem(value: '', child: Text(l10n.financeNone)),
                for (final cat in relevantCategories)
                  DropdownMenuItem(value: cat.id, child: Text(cat.name)),
              ],
              onChanged: (v) => setState(() => _categoryId = v ?? ''),
            ),
            const SizedBox(height: Space.md),
            FinanceDropdown<String>(
              label: l10n.financePayee,
              value: payeeValue,
              items: [
                DropdownMenuItem(value: '', child: Text(l10n.financeNone)),
                for (final p in payees)
                  DropdownMenuItem(value: p.id, child: Text(p.name)),
              ],
              onChanged: (v) => setState(() => _payeeId = v ?? ''),
            ),
          ] else ...[
            const SizedBox(height: Space.md),
            AppTextField(label: l10n.financeFee, controller: _fee),
          ],
          const SizedBox(height: Space.md),
          AppTextField(
            label: l10n.financeDescription,
            controller: _description,
            maxLines: 2,
          ),
          if (!isTransfer) ...[
            const SizedBox(height: Space.md),
            EntityRefField(
              label: l10n.formProjectLabel,
              types: const [EntityTypes.project],
              value: _project,
              onChanged: (value) => setState(() => _project = value),
            ),
            const SizedBox(height: Space.md),
            EntityRefField(
              label: l10n.formGoalLabel,
              types: const [EntityTypes.goal],
              value: _goal,
              onChanged: (value) => setState(() => _goal = value),
            ),
            const SizedBox(height: Space.md),
            EntityRefField(
              label: l10n.formPersonLabel,
              types: const [EntityTypes.contact],
              value: _person,
              onChanged: (value) => setState(() => _person = value),
            ),
          ],
          const SizedBox(height: Space.md),
          AreaSelectorField(
            areaId: _areaId,
            onChanged: (area) => setState(() => _areaId = area?.id),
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
                label: l10n.financeAddTransaction,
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
