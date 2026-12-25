import 'package:flutter_test/flutter_test.dart';
import 'package:personal_os/features/finance/domain/finance.dart';

void main() {
  group('amounts and percentages', () {
    test('amounts stay as backend decimal strings', () {
      expect(parseAmountString('12345678901234567890.123456'), '12345678901234567890.123456');
      expect(parseAmountString('  42.50 '), '42.50');
      expect(parseAmountString(''), isNull);
      expect(parseAmountString(null), isNull);
    });

    test('percentageBarFactor clamps layout factor only', () {
      expect(percentageBarFactor('50'), 0.5);
      expect(percentageBarFactor('150'), 1.0);
      expect(percentageBarFactor('-10'), 0.0);
      expect(percentageBarFactor('abc'), isNull);
      expect(percentageBarFactor(null), isNull);
    });
  });

  group('account parsing', () {
    test('FinanceAccount.fromJson parses wire fields', () {
      final a = FinanceAccount.fromJson({
        'id': 'acc-1',
        'owner_id': 'u-1',
        'name': 'Main checking',
        'account_type': 'credit_card',
        'currency_code': 'IRR',
        'current_balance': '1000000.00',
        'functional_currency_code': 'USD',
        'functional_balance': '12.34',
        'institution': 'Bank',
        'description': 'Salary account',
        'is_active': false,
        'is_hidden': true,
        'sort_order': 3,
      });
      expect(a.id, 'acc-1');
      expect(a.ownerId, 'u-1');
      expect(a.accountType, FinanceAccountType.creditCard);
      expect(a.currentBalance, '1000000.00');
      expect(a.functionalCurrencyCode, 'USD');
      expect(a.functionalBalance, '12.34');
      expect(a.isActive, isFalse);
      expect(a.isHidden, isTrue);
      expect(a.sortOrder, 3);
    });

    test('FinanceAccount.fromJson tolerates missing and unknown values', () {
      final a = FinanceAccount.fromJson({'id': 7, 'account_type': 'mystery'});
      expect(a.id, '7');
      expect(a.accountType, FinanceAccountType.other);
      expect(a.currencyCode, 'IRR');
      expect(a.currentBalance, isNull);
      expect(a.isActive, isTrue);
    });
  });

  group('transaction and summary parsing', () {
    test('FinanceTransaction.fromJson parses type, names and reconciliation', () {
      final tx = FinanceTransaction.fromJson({
        'id': 'tx-1',
        'account_id': 'acc-1',
        'account_name': 'Checking',
        'category_id': 'cat-1',
        'category_name': 'Food',
        'payee_name': 'Cafe',
        'amount': '-12.50',
        'currency_code': 'EUR',
        'transaction_type': 'expense',
        'date': '2026-02-10',
        'description': 'Lunch',
        'is_reconciled': true,
      });
      expect(tx.transactionType, FinanceTransactionType.expense);
      expect(tx.amount, '-12.50');
      expect(tx.accountName, 'Checking');
      expect(tx.categoryName, 'Food');
      expect(tx.payeeName, 'Cafe');
      expect(tx.isReconciled, isTrue);
      expect(tx.description, 'Lunch');
    });

    test('FinanceTransaction.fromJson handles unknown type and missing fields', () {
      final tx = FinanceTransaction.fromJson({'id': 9, 'transaction_type': 'refund'});
      expect(tx.id, '9');
      expect(tx.transactionType, FinanceTransactionType.unknown);
      expect(tx.transactionType.isKnown, isFalse);
      expect(tx.date, isNull);
    });

    test('TransactionSummary.fromJson parses server totals', () {
      final s = TransactionSummary.fromJson({
        'total_income': '100.00',
        'total_expenses': '40.50',
        'net_amount': '59.50',
        'transaction_count': 4,
        'currency_code': 'USD',
        'is_surplus': true,
      });
      expect(s.totalIncome, '100.00');
      expect(s.totalExpenses, '40.50');
      expect(s.netAmount, '59.50');
      expect(s.transactionCount, 4);
      expect(s.isSurplus, isTrue);
    });
  });

  group('categories, payees and budgets', () {
    test('FinanceCategory and FinancePayee parse with defaults', () {
      final cat = FinanceCategory.fromJson({
        'id': 'c-1',
        'name': 'Salary',
        'category_type': 'income',
        'color': '#00ff00',
        'is_active': false,
      });
      expect(cat.categoryType, FinanceTransactionType.income);
      expect(cat.isActive, isFalse);
      final payee = FinancePayee.fromJson({'id': 'p-1', 'name': 'Employer'});
      expect(payee.name, 'Employer');
    });

    test('FinanceBudget.fromJson and BudgetPerformance.fromJson', () {
      final b = FinanceBudget.fromJson({
        'id': 'b-1',
        'name': 'Groceries',
        'category_id': 'c-1',
        'category_name': 'Food',
        'amount': '500.00',
        'currency_code': 'USD',
        'period': 'monthly',
        'period_start': '2026-02-01',
        'period_end': '2026-02-28',
        'alert_threshold': '0.80',
        'rollover': true,
      });
      expect(b.period, FinanceBudgetPeriod.monthly);
      expect(b.amount, '500.00');
      expect(b.rollover, isTrue);
      expect(b.periodStart, isNotNull);

      final perf = BudgetPerformance.fromJson({
        'spent': '350.00',
        'remaining': '150.00',
        'percentage_used': '70.0',
        'is_over_budget': false,
        'is_near_limit': true,
      });
      expect(perf.spent, '350.00');
      expect(perf.percentageUsed, '70.0');
      expect(perf.isNearLimit, isTrue);
      expect(perf.isOverBudget, isFalse);
    });
  });

  group('reports parsing', () {
    test('NetWorthReport.fromJson parses backend totals', () {
      final r = NetWorthReport.fromJson({
        'total_assets': '1000.00',
        'total_liabilities': '250.00',
        'net_worth': '750.00',
        'functional_currency': 'USD',
        'as_of': '2026-02-15',
      });
      expect(r.totalAssets, '1000.00');
      expect(r.totalLiabilities, '250.00');
      expect(r.netWorth, '750.00');
      expect(r.functionalCurrency, 'USD');
      expect(r.asOf, isNotNull);
    });

    test('CashFlowReport.fromJson parses points and skips non-maps', () {
      final r = CashFlowReport.fromJson({
        'start_date': '2026-02-01',
        'end_date': '2026-02-28',
        'group_by': 'month',
        'points': [
          {'period': '2026-02', 'income': '100', 'expenses': '60', 'net': '40', 'currency_code': 'USD'},
          'bad-entry',
        ],
        'total_income': '100',
        'total_expenses': '60',
        'net_cash_flow': '40',
        'currency_code': 'USD',
      });
      expect(r.points, hasLength(1));
      expect(r.points.first.period, '2026-02');
      expect(r.points.first.net, '40');
      expect(r.netCashFlow, '40');
    });

    test('SpendingByCategoryReport.fromJson parses items and percentages', () {
      final r = SpendingByCategoryReport.fromJson({
        'items': [
          {
            'category_id': 'c-1',
            'category_name': 'Food',
            'category_type': 'expense',
            'amount': '80.00',
            'currency_code': 'USD',
            'transaction_count': 3,
            'percentage': '80.0',
          },
          {'category_id': 'c-2', 'category_name': 'Transport', 'amount': '20.00', 'percentage': '20.0'},
        ],
        'total': '100.00',
        'currency_code': 'USD',
      });
      expect(r.items, hasLength(2));
      expect(r.items.first.categoryName, 'Food');
      expect(r.items.first.transactionCount, 3);
      expect(r.items.first.percentage, '80.0');
      expect(r.total, '100.00');
      final empty = SpendingByCategoryReport.fromJson(const {});
      expect(empty.items, isEmpty);
    });
  });

  group('drafts', () {
    test('AccountDraft create and update payloads match serializers', () {
      const draft = AccountDraft(
        name: '  Wallet ',
        accountType: FinanceAccountType.cash,
        currencyCode: ' usd ',
        initialBalance: ' 10.00 ',
        institution: 'Bank',
      );
      final create = draft.toCreateJson();
      expect(create['name'], 'Wallet');
      expect(create['account_type'], 'cash');
      expect(create['currency_code'], 'USD');
      expect(create['initial_balance'], '10.00');
      expect(create['functional_currency_code'], 'USD');
      expect(create['institution'], 'Bank');
      expect(create.containsKey('account_number'), isFalse);

      final update = draft.toUpdateJson();
      expect(update.keys, containsAll(['name', 'account_type', 'institution', 'account_number', 'description']));
      expect(update.containsKey('currency_code'), isFalse);
      expect(update.containsKey('initial_balance'), isFalse);
    });

    test('TransactionDraft income/expense payloads and action', () {
      final date = DateTime(2026, 2, 10);
      final income = TransactionDraft(
        type: FinanceTransactionType.income,
        accountId: 'acc-1',
        amount: ' 50.00 ',
        currencyCode: 'usd',
        date: date,
        categoryId: 'cat-1',
        payeeId: 'pay-1',
        description: ' Bonus ',
      );
      expect(income.action, 'income');
      final json = income.toJson();
      expect(json['account_id'], 'acc-1');
      expect(json['amount'], '50.00');
      expect(json['currency_code'], 'USD');
      expect(json['date'], '2026-02-10');
      expect(json['category_id'], 'cat-1');
      expect(json['payee_id'], 'pay-1');
      expect(json['description'], 'Bonus');
      expect(json.containsKey('to_account_id'), isFalse);
      expect(json.containsKey('from_account_id'), isFalse);

      final unknown = TransactionDraft(
        type: FinanceTransactionType.unknown,
        accountId: 'acc-1',
        amount: '5',
        date: DateTime(2026, 1, 1),
      );
      expect(unknown.action, 'expense');
    });

    test('TransactionDraft transfer payload uses from/to accounts and fee', () {
      final transfer = TransactionDraft(
        type: FinanceTransactionType.transfer,
        accountId: 'acc-1',
        toAccountId: 'acc-2',
        amount: '25.00',
        currencyCode: 'USD',
        date: DateTime(2026, 3, 1),
        categoryId: 'ignored',
        fee: '1.50',
        description: 'Move funds',
      );
      final json = transfer.toJson();
      expect(transfer.action, 'transfer');
      expect(json['from_account_id'], 'acc-1');
      expect(json['to_account_id'], 'acc-2');
      expect(json['fee'], '1.50');
      expect(json.containsKey('account_id'), isFalse);
      expect(json.containsKey('category_id'), isFalse);
    });

    test('BudgetDraft payload formats dates and defaults threshold', () {
      final draft = BudgetDraft(
        name: ' Fuel ',
        amount: '200.00',
        currencyCode: 'usd',
        period: FinanceBudgetPeriod.quarterly,
        periodStart: DateTime(2026, 1, 1),
        periodEnd: DateTime(2026, 3, 31),
        categoryId: 'cat-9',
        alertThreshold: ' ',
      );
      final json = draft.toJson();
      expect(json['name'], 'Fuel');
      expect(json['currency_code'], 'USD');
      expect(json['period'], 'quarterly');
      expect(json['period_start'], '2026-01-01');
      expect(json['period_end'], '2026-03-31');
      expect(json['category_id'], 'cat-9');
      expect(json['alert_threshold'], '0.80');
      expect(json['is_active'], isTrue);
    });
  });
}
