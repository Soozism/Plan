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

class FinanceBudgetsSection extends ConsumerWidget {
  const FinanceBudgetsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final budgets = ref.watch(financeBudgetOverviewProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: AppButton(
            label: l10n.financeNewBudget,
            icon: Icons.add_rounded,
            variant: AppButtonVariant.secondary,
            onPressed: () => showBudgetEditor(context, ref),
          ),
        ),
        const SizedBox(height: Space.md),
        Expanded(
          child: AppPanel(
            flush: true,
            child: AsyncRegion<List<BudgetOverview>>(
              value: budgets,
              loading: const Padding(
                  padding: EdgeInsets.all(Space.lg),
                  child: SkeletonRows(rows: 4)),
              isEmpty: (items) => items.isEmpty,
              empty: EmptyState(
                title: l10n.financeNoBudgets,
                body: l10n.financeNoBudgetsBody,
                icon: Icons.savings_outlined,
                action: AppButton(
                  label: l10n.financeNewBudget,
                  icon: Icons.add_rounded,
                  onPressed: () => showBudgetEditor(context, ref),
                ),
              ),
              onRetry: () => ref.invalidate(financeBudgetOverviewProvider),
              builder: (items) => RefreshIndicator(
                onRefresh: () =>
                    ref.refresh(financeBudgetOverviewProvider.future),
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: items.length,
                  separatorBuilder: (ctx, _) =>
                      Divider(height: 1, color: ctx.colors.divider),
                  itemBuilder: (ctx, i) => _BudgetRow(
                    overview: items[i],
                    onEdit: () =>
                        showBudgetEditor(context, ref, budget: items[i].budget),
                    onDelete: () =>
                        _deleteBudget(context, ref, items[i].budget),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _deleteBudget(
      BuildContext context, WidgetRef ref, FinanceBudget budget) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirmFinanceAction(
      context,
      title: l10n.financeDeleteBudgetTitle,
      body: l10n.financeDeleteBudgetBody(budget.name),
      confirmLabel: l10n.delete,
    );
    if (!ok || !context.mounted) return;
    final error = await deleteBudget(ref, budget.id);
    if (!context.mounted) return;
    showFinanceSnack(
        context,
        error == null
            ? l10n.financeBudgetDeleted
            : localizedErrorMessage(l10n, error));
  }
}

class _BudgetRow extends StatelessWidget {
  const _BudgetRow(
      {required this.overview, required this.onEdit, required this.onDelete});

  final BudgetOverview overview;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final b = overview.budget;
    final perf = overview.performance;
    final locale = Localizations.localeOf(context).toLanguageTag();

    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.name,
                        style: t.heading,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: Space.xs),
                    Wrap(
                      spacing: Space.xs,
                      runSpacing: Space.xs,
                      children: [
                        AppBadge(
                            label: financeBudgetPeriodLabel(l10n, b.period),
                            tone: BadgeTone.accent),
                        AppBadge(
                            label: currencyLabel(b.currencyCode, locale),
                            tone: BadgeTone.neutral),
                        if (b.categoryName != null)
                          AppBadge(
                              label: b.categoryName!, tone: BadgeTone.info),
                        if (!b.isActive)
                          AppBadge(
                              label: l10n.financeInactive,
                              tone: BadgeTone.warning),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatMoney(b.amount, b.currencyCode, locale,
                        unknown: l10n.financeUnknown),
                    style: t.heading,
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
                            Text(l10n.financeEditBudget, style: t.body),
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
            ],
          ),
          const SizedBox(height: Space.sm),
          if (perf == null)
            Text(l10n.financePerformanceUnavailable, style: t.caption)
          else
            _BudgetPerformanceView(performance: perf, currency: b.currencyCode),
        ],
      ),
    );
  }
}

class _BudgetPerformanceView extends StatelessWidget {
  const _BudgetPerformanceView(
      {required this.performance, required this.currency});

  final BudgetPerformance performance;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.type;
    final tone = performance.isOverBudget
        ? c.error
        : (performance.isNearLimit ? c.warning : c.accent);
    final locale = Localizations.localeOf(context).toLanguageTag();

    Widget stat(String label, String value) => Wrap(
          spacing: Space.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('$label:', style: t.caption),
            Text(value, style: t.body.copyWith(fontWeight: FontWeight.w600)),
          ],
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: Space.lg,
          runSpacing: Space.xs,
          children: [
            stat(
                l10n.financeSpent,
                formatMoney(performance.spent, currency, locale,
                    unknown: l10n.financeUnknown)),
            stat(
                l10n.financeRemaining,
                formatMoney(performance.remaining, currency, locale,
                    unknown: l10n.financeUnknown)),
            stat(
              l10n.financePercentUsed,
              l10n.financePercentValue(
                  performance.percentageUsed ?? l10n.financeUnknown),
            ),
          ],
        ),
        const SizedBox(height: Space.xs),
        FinancePercentBar(percentage: performance.percentageUsed, tone: tone),
        if (performance.isOverBudget || performance.isNearLimit) ...[
          const SizedBox(height: Space.xs),
          Wrap(
            spacing: Space.xs,
            runSpacing: Space.xs,
            children: [
              if (performance.isNearLimit)
                AppBadge(label: l10n.financeNearLimit, tone: BadgeTone.warning),
              if (performance.isOverBudget)
                AppBadge(label: l10n.financeOverBudget, tone: BadgeTone.error),
            ],
          ),
        ],
      ],
    );
  }
}

Future<void> showBudgetEditor(BuildContext context, WidgetRef ref,
    {FinanceBudget? budget, String? initialAreaId, String? initialProjectId}) {
  return showFinanceEditor(
      context,
      _BudgetEditor(
          budget: budget,
          initialAreaId: initialAreaId,
          initialProjectId: initialProjectId));
}

class _BudgetEditor extends ConsumerStatefulWidget {
  const _BudgetEditor({this.budget, this.initialAreaId, this.initialProjectId});

  final FinanceBudget? budget;
  final String? initialAreaId;
  final String? initialProjectId;

  @override
  ConsumerState<_BudgetEditor> createState() => _BudgetEditorState();
}

class _BudgetEditorState extends ConsumerState<_BudgetEditor> {
  late final TextEditingController _name;
  late final TextEditingController _amount;
  late final TextEditingController _currency;
  late final TextEditingController _alertThreshold;
  late final TextEditingController _description;
  late FinanceBudgetPeriod _period;
  late DateTime _periodStart;
  late DateTime _periodEnd;
  String _categoryId = '';
  String? _areaId;
  String? _areaName;
  String? _areaColor;
  EntityRef? _project;
  bool _rollover = false;
  bool _saving = false;
  AppError? _error;

  @override
  void initState() {
    super.initState();
    final b = widget.budget;
    final range = ReportRange.currentMonth();
    _name = TextEditingController(text: b?.name ?? '');
    _amount = TextEditingController(text: b?.amount ?? '');
    _currency =
        TextEditingController(text: b?.currencyCode ?? defaultCurrencyCode);
    _alertThreshold = TextEditingController(text: b?.alertThreshold ?? '0.80');
    _description = TextEditingController(text: b?.description ?? '');
    _period = b?.period ?? FinanceBudgetPeriod.monthly;
    _periodStart = b?.periodStart ?? range.start;
    _periodEnd = b?.periodEnd ?? range.end;
    _categoryId = b?.categoryId ?? '';
    _rollover = b?.rollover ?? false;
    _areaId = b?.areaId ?? widget.initialAreaId;
    _areaName = b?.areaName;
    _areaColor = b?.areaColor;
    final projectId = b?.projectId ?? widget.initialProjectId;
    _project = projectId == null
        ? null
        : EntityRef(type: EntityTypes.project, id: projectId, title: '');
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _currency.dispose();
    _alertThreshold.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool start}) async {
    final current = start ? _periodStart : _periodEnd;
    final picked = await pickFinanceDate(context, current);
    if (picked == null) return;
    setState(() {
      if (start) {
        _periodStart = picked;
      } else {
        _periodEnd = picked;
      }
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_name.text.trim().isEmpty) {
      setState(() => _error = ValidationError(fieldErrors: {
            'name': [l10n.financeNameRequired]
          }));
      return;
    }
    if (_amount.text.trim().isEmpty) {
      setState(() => _error = ValidationError(fieldErrors: {
            'amount': [l10n.financeAmountRequired]
          }));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final existing = widget.budget;
    final error = await saveBudget(
      ref,
      existing: existing,
      draft: BudgetDraft(
        name: _name.text,
        amount: _amount.text,
        currencyCode: _currency.text,
        period: _period,
        periodStart: _periodStart,
        periodEnd: _periodEnd,
        categoryId: _categoryId.isEmpty ? null : _categoryId,
        isActive: existing?.isActive ?? true,
        rollover: _rollover,
        alertThreshold: _alertThreshold.text,
        description: _description.text,
        areaId: _areaId,
        projectId: _project?.id,
        goalId: existing?.goalId,
      ),
    );
    if (!mounted) return;
    if (error == null) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(
        SnackBar(
            content: Text(existing == null
                ? l10n.financeBudgetCreated
                : l10n.financeBudgetSaved)),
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
    final t = context.type;
    final isEdit = widget.budget != null;
    final categories =
        ref.watch(financeCategoriesProvider).value ?? const <FinanceCategory>[];
    final knownPeriods = [
      FinanceBudgetPeriod.weekly,
      FinanceBudgetPeriod.monthly,
      FinanceBudgetPeriod.quarterly,
      FinanceBudgetPeriod.yearly,
      FinanceBudgetPeriod.custom,
    ];
    final fieldErrors = _error is ValidationError
        ? (_error as ValidationError).fieldErrors
        : const <String, List<String>>{};
    final categoryValue =
        categories.any((cat) => cat.id == _categoryId) ? _categoryId : '';

    return Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FinanceEditorHeader(
              title: isEdit ? l10n.financeEditBudget : l10n.financeNewBudget),
          const SizedBox(height: Space.md),
          if (_error != null) ...[
            AppNotice(
                message: localizedErrorMessage(l10n, _error!),
                tone: BadgeTone.error),
            const SizedBox(height: Space.md),
          ],
          AppTextField(
            label: l10n.financeBudgetName,
            controller: _name,
            autofocus: !isEdit,
            errorText: fieldErrors['name']?.first,
          ),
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: FinanceDropdown<FinanceBudgetPeriod>(
                  label: l10n.financePeriod,
                  value: knownPeriods.contains(_period)
                      ? _period
                      : FinanceBudgetPeriod.monthly,
                  items: [
                    for (final p in knownPeriods)
                      DropdownMenuItem(
                          value: p,
                          child: Text(financeBudgetPeriodLabel(l10n, p))),
                  ],
                  onChanged: (v) => setState(() => _period = v ?? _period),
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: FinanceDropdown<String>(
                  label: l10n.financeCategory,
                  value: categoryValue,
                  items: [
                    DropdownMenuItem(value: '', child: Text(l10n.financeNone)),
                    for (final cat in categories.where((cat) => cat.isActive))
                      DropdownMenuItem(value: cat.id, child: Text(cat.name)),
                  ],
                  onChanged: (v) => setState(() => _categoryId = v ?? ''),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: FinanceDateField(
                  label: l10n.financePeriodStart,
                  value: _periodStart,
                  onPick: () => _pickDate(start: true),
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: FinanceDateField(
                  label: l10n.financePeriodEnd,
                  value: _periodEnd,
                  onPick: () => _pickDate(start: false),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          AppTextField(
            label: l10n.financeAlertThreshold,
            controller: _alertThreshold,
            helper: l10n.financeAlertThresholdHint,
          ),
          const SizedBox(height: Space.sm),
          Row(
            children: [
              Checkbox(
                value: _rollover,
                onChanged: (v) => setState(() => _rollover = v ?? false),
                              ),
              const SizedBox(width: Space.xs),
              Expanded(child: Text(l10n.financeRollover, style: t.body)),
            ],
          ),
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
          const SizedBox(height: Space.md),
          EntityRefField(
            label: l10n.formProjectLabel,
            types: const [EntityTypes.project],
            value: _project,
            onChanged: (value) => setState(() => _project = value),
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
                label: isEdit ? l10n.save : l10n.financeNewBudget,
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
