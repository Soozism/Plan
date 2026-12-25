# Default/functional currency is now Iranian Rial (IRR), not USD.
#
# AlterField changes only the model default for new rows; existing rows
# keep whatever currency they already have and no amounts are converted.
# Also normalizes legacy Transaction rows that stored
# "TransactionCategory.TRANSFER" (str(enum_member)) instead of "transfer"
# (create_transfer stored the enum object; migration 0003 fixed the
# other fields with this problem but not this one).

from django.db import migrations, models


def normalize_legacy_transaction_types(apps, schema_editor):
    Transaction = apps.get_model("finance", "Transaction")
    for legacy, correct in {
        "TransactionCategory.INCOME": "income",
        "TransactionCategory.EXPENSE": "expense",
        "TransactionCategory.TRANSFER": "transfer",
    }.items():
        Transaction.objects.filter(transaction_type=legacy).update(
            transaction_type=correct
        )


class Migration(migrations.Migration):
    dependencies = [
        ("finance", "0003_fix_enum_defaults"),
    ]

    operations = [
        migrations.AlterField(
            model_name="financialaccount",
            name="currency_code",
            field=models.CharField(default="IRR", max_length=3),
        ),
        migrations.AlterField(
            model_name="financialaccount",
            name="functional_currency_code",
            field=models.CharField(default="IRR", max_length=3),
        ),
        migrations.AlterField(
            model_name="journalentry",
            name="functional_currency_code",
            field=models.CharField(default="IRR", max_length=3),
        ),
        migrations.AlterField(
            model_name="transaction",
            name="currency_code",
            field=models.CharField(default="IRR", max_length=3),
        ),
        migrations.AlterField(
            model_name="budget",
            name="currency_code",
            field=models.CharField(default="IRR", max_length=3),
        ),
        migrations.AlterField(
            model_name="recurringtransaction",
            name="currency_code",
            field=models.CharField(default="IRR", max_length=3),
        ),
        migrations.RunPython(
            normalize_legacy_transaction_types, migrations.RunPython.noop
        ),
    ]
