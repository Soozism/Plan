# Fix plain-Enum defaults/choices that stored str(enum_member)
# (e.g. "ReconciliationStatus.UNRECONCILED") instead of the enum value,
# and normalize any such legacy rows.

from django.db import migrations, models


# (model_name, field_name, {legacy_stored_value: correct_value})
LEGACY_VALUES = [
    ("FinancialAccount", "account_type", {
        "AccountType.CHECKING": "checking",
        "AccountType.SAVINGS": "savings",
        "AccountType.CREDIT_CARD": "credit_card",
        "AccountType.INVESTMENT": "investment",
        "AccountType.LOAN": "loan",
        "AccountType.CASH": "cash",
        "AccountType.CRYPTO": "crypto",
        "AccountType.OTHER": "other",
    }),
    ("ExchangeRate", "provider", {
        "ExchangeRateProvider.MANUAL": "manual",
        "ExchangeRateProvider.FIXER": "fixer",
        "ExchangeRateProvider.EXCHANGERATE_API": "exchangerate_api",
        "ExchangeRateProvider.OPEN_EXCHANGE_RATES": "open_exchange_rates",
        "ExchangeRateProvider.CUSTOM": "custom",
    }),
    ("Budget", "period", {
        "BudgetPeriod.WEEKLY": "weekly",
        "BudgetPeriod.MONTHLY": "monthly",
        "BudgetPeriod.QUARTERLY": "quarterly",
        "BudgetPeriod.YEARLY": "yearly",
        "BudgetPeriod.CUSTOM": "custom",
    }),
    ("Reconciliation", "status", {
        "ReconciliationStatus.UNRECONCILED": "unreconciled",
        "ReconciliationStatus.RECONCILED": "reconciled",
        "ReconciliationStatus.PARTIAL": "partial",
    }),
]


def normalize_legacy_enum_values(apps, schema_editor):
    for model_name, field_name, mapping in LEGACY_VALUES:
        model = apps.get_model("finance", model_name)
        for legacy, correct in mapping.items():
            model.objects.filter(**{field_name: legacy}).update(
                **{field_name: correct}
            )


class Migration(migrations.Migration):
    dependencies = [
        ("finance", "0002_alter_category_category_type_and_more"),
    ]

    operations = [
        migrations.AlterField(
            model_name="financialaccount",
            name="account_type",
            field=models.CharField(
                choices=[
                    ("checking", "Checking"),
                    ("savings", "Savings"),
                    ("credit_card", "Credit Card"),
                    ("investment", "Investment"),
                    ("loan", "Loan"),
                    ("cash", "Cash"),
                    ("crypto", "Cryptocurrency"),
                    ("other", "Other"),
                ],
                default="checking",
                max_length=20,
            ),
        ),
        migrations.AlterField(
            model_name="exchangerate",
            name="provider",
            field=models.CharField(
                choices=[
                    ("manual", "Manual"),
                    ("fixer", "Fixer.io"),
                    ("exchangerate_api", "ExchangeRate-API"),
                    ("open_exchange_rates", "Open Exchange Rates"),
                    ("custom", "Custom"),
                ],
                default="manual",
                max_length=30,
            ),
        ),
        migrations.AlterField(
            model_name="budget",
            name="period",
            field=models.CharField(
                choices=[
                    ("weekly", "Weekly"),
                    ("monthly", "Monthly"),
                    ("quarterly", "Quarterly"),
                    ("yearly", "Yearly"),
                    ("custom", "Custom"),
                ],
                default="monthly",
                max_length=20,
            ),
        ),
        migrations.AlterField(
            model_name="reconciliation",
            name="status",
            field=models.CharField(
                choices=[
                    ("unreconciled", "Unreconciled"),
                    ("reconciled", "Reconciled"),
                    ("partial", "Partial"),
                ],
                default="unreconciled",
                max_length=20,
            ),
        ),
        migrations.RunPython(
            normalize_legacy_enum_values, migrations.RunPython.noop
        ),
    ]
