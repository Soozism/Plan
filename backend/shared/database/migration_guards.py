"""Idempotent migration operations for schema drift tolerance.

The production (local Docker/Postgres) database can be ahead of the
migration history: a column/table/index may already exist even though
Django has no record of the migration that creates it (e.g. a column
added by an earlier build of the same migration file, or a partially
applied run).  Plain ``AddField``/``CreateModel`` then crash with
``DuplicateColumn``/``already exists`` and block every later migration.

These subclasses keep the exact state behaviour of the stock Django
operations (so ``makemigrations --check`` and the migration graph are
unchanged) but guard the database step with introspection: if the
target column/table/index/constraint already exists, the database
step is skipped; on a fresh database they behave exactly like the
stock operations.  Works on PostgreSQL and SQLite.

Do NOT delete this module: historical migrations import it.
"""
from django.db import migrations


def _table_names(schema_editor):
    with schema_editor.connection.cursor() as cursor:
        return set(schema_editor.connection.introspection.table_names(cursor))


def _column_names(schema_editor, table):
    with schema_editor.connection.cursor() as cursor:
        description = schema_editor.connection.introspection.get_table_description(
            cursor, table
        )
    return {field.name for field in description}


def _constraint_names(schema_editor, table):
    with schema_editor.connection.cursor() as cursor:
        constraints = schema_editor.connection.introspection.get_constraints(
            cursor, table
        )
    return set(constraints)


def _make_deferred_idempotent(schema_editor, start):
    """Rewrite deferred CREATE INDEX to IF NOT EXISTS (PG/SQLite).

    FK index creation is deferred to schema-editor exit, after the
    operation that queued it; a rename+re-add of the same field name
    (category -> legacy_category, then a new category FK) leaves the
    old index holding the generated name, so the deferred CREATE
    INDEX crashes with DuplicateTable at exit, outside the guard.
    """
    if schema_editor.connection.vendor not in ("postgresql", "sqlite"):
        return
    for i in range(start, len(schema_editor.deferred_sql)):
        sql = schema_editor.deferred_sql[i]
        # Deferred entries are usually ddl_references.Statement objects
        # (template + parts), not plain strings; rewrite the template.
        template = getattr(sql, "template", None)
        text = template if isinstance(template, str) else sql
        if not isinstance(text, str):
            continue
        stripped = text.lstrip()
        upper = stripped.upper()
        for prefix in ("CREATE UNIQUE INDEX ", "CREATE INDEX "):
            if upper.startswith(prefix) and "IF NOT EXISTS" not in upper:
                rewritten = (
                    stripped[: len(prefix)] + "IF NOT EXISTS " + stripped[len(prefix):]
                )
                if isinstance(template, str):
                    sql.template = rewritten
                else:
                    schema_editor.deferred_sql[i] = rewritten
                break


def _free_auto_index_name(schema_editor, table, column):
    """Rename a stale index squatting on ``column``'s auto index name.

    Returns True when an index already covers ``column`` under the
    auto name.  When the name is held by an index on other columns
    (the legacy column after a rename), that index is renamed aside
    so the deferred FK index creation can use the name, and False is
    returned.
    """
    auto_name = schema_editor._create_index_name(table, [column])
    with schema_editor.connection.cursor() as cursor:
        constraints = schema_editor.connection.introspection.get_constraints(
            cursor, table
        )
    info = constraints.get(auto_name)
    if not info or not info.get("index"):
        return False
    if list(info.get("columns") or []) == [column]:
        return True
    if info.get("unique") or info.get("primary_key") or info.get("foreign_key"):
        return False
    other = "_".join(info.get("columns") or ["legacy"])
    new_name = f"{table}_{other}_legacy_idx"[:60]
    suffix = 1
    while new_name in constraints:
        suffix += 1
        new_name = f"{table}_{other}_legacy{suffix}_idx"[:60]
    qn = schema_editor.quote_name
    vendor = schema_editor.connection.vendor
    if vendor == "postgresql":
        schema_editor.execute(
            f"ALTER INDEX {qn(auto_name)} RENAME TO {qn(new_name)}"
        )
    elif vendor == "sqlite":
        cols = ", ".join(qn(c) for c in info["columns"])
        schema_editor.execute(f"DROP INDEX {qn(auto_name)}")
        schema_editor.execute(
            f"CREATE INDEX {qn(new_name)} ON {qn(table)} ({cols})"
        )
    return False


def _free_through_names(schema_editor, through_table):
    """Rename legacy through-table constraints/indexes squatting on names
    the new through table will generate (PostgreSQL only).

    Renaming an M2M field (tags -> legacy_tags) renames the through
    table but NOT its unique/FK constraint and index names, which keep
    the old table-name prefix.  Re-adding ``tags`` then generates the
    exact same names for the new through table; the unique constraint
    is deferred SQL (``ALTER TABLE ... ADD CONSTRAINT ..._uniq``,
    which has no IF NOT EXISTS form) and crashes at schema-editor
    exit with DuplicateTable -- even on a fresh database.  Rename
    every constraint/index on OTHER tables whose name starts with the
    new through table's name, prefixing it with its own table name.
    """
    if schema_editor.connection.vendor != "postgresql":
        return
    qn = schema_editor.quote_name
    with schema_editor.connection.cursor() as cursor:
        cursor.execute(
            """
            SELECT c.conname, t.relname
            FROM pg_constraint c
            JOIN pg_class t ON t.oid = c.conrelid
            JOIN pg_namespace n ON n.oid = t.relnamespace
            WHERE n.nspname NOT IN ('pg_catalog', 'information_schema')
              AND t.relname <> %s
              AND c.conname LIKE %s
            """,
            [through_table, through_table + "%"],
        )
        constraints = cursor.fetchall()
        cursor.execute(
            """
            SELECT i.relname, t.relname
            FROM pg_class i
            JOIN pg_index x ON x.indexrelid = i.oid
            JOIN pg_class t ON t.oid = x.indrelid
            JOIN pg_namespace n ON n.oid = t.relnamespace
            WHERE n.nspname NOT IN ('pg_catalog', 'information_schema')
              AND t.relname <> %s
              AND i.relname LIKE %s
              AND NOT EXISTS (
                  SELECT 1 FROM pg_constraint c WHERE c.conindid = i.oid
              )
            """,
            [through_table, through_table + "%"],
        )
        indexes = cursor.fetchall()
        cursor.execute(
            "SELECT relname FROM pg_class "
            "WHERE relnamespace = 'public'::regnamespace"
        )
        taken = {row[0] for row in cursor.fetchall()}

    def renamed(name, owner_table):
        base = (owner_table + name[len(through_table):])[:63]
        candidate, suffix = base, 1
        while candidate in taken:
            suffix += 1
            candidate = (base[: 63 - len(str(suffix)) - 1] + f"_{suffix}")[:63]
        taken.add(candidate)
        return candidate

    for name, owner_table in constraints:
        schema_editor.execute(
            f"ALTER TABLE {qn(owner_table)} RENAME CONSTRAINT "
            f"{qn(name)} TO {qn(renamed(name, owner_table))}"
        )
    for name, owner_table in indexes:
        schema_editor.execute(
            f"ALTER INDEX {qn(name)} RENAME TO {qn(renamed(name, owner_table))}"
        )


def _model_table(state, app_label, model_name):
    model = state.apps.get_model(app_label, model_name)
    return model._meta.db_table


def _referenced_columns_missing(schema_editor, table, field_names, state, app_label, model_name):
    """True when an index/constraint references columns the (drifted)
    table does not have yet; creating it would crash, so skip it."""
    model = state.apps.get_model(app_label, model_name)
    columns = _column_names(schema_editor, table)
    for name in field_names or []:
        if not isinstance(name, str):
            continue
        field_name = name.lstrip("-")
        try:
            field = model._meta.get_field(field_name)
        except Exception:
            continue
        if getattr(field, "column", None) and field.column not in columns:
            return True
    return False


class GuardedAddField(migrations.AddField):
    """AddField that skips the DDL when the column/through-table exists."""

    def database_forwards(self, app_label, schema_editor, from_state, to_state):
        model = to_state.apps.get_model(app_label, self.model_name)
        field = model._meta.get_field(self.name)
        if field.many_to_many:
            through_table = field.remote_field.through._meta.db_table
            if through_table in _table_names(schema_editor):
                return
            _free_through_names(schema_editor, through_table)
        else:
            table = model._meta.db_table
            if table in _table_names(schema_editor) and field.column in _column_names(
                schema_editor, table
            ):
                # Partially applied earlier: column exists but its FK
                # index may never have been created (deferred SQL lost
                # to the DuplicateTable crash).  Ensure it now.
                if field.db_index and not field.unique:
                    if not _free_auto_index_name(schema_editor, table, field.column):
                        qn = schema_editor.quote_name
                        auto_name = schema_editor._create_index_name(table, [field.column])
                        schema_editor.execute(
                            f"CREATE INDEX IF NOT EXISTS {qn(auto_name)} "
                            f"ON {qn(table)} ({qn(field.column)})"
                        )
                return
            if field.db_index and not field.unique:
                _free_auto_index_name(schema_editor, table, field.column)
        start = len(schema_editor.deferred_sql)
        super().database_forwards(app_label, schema_editor, from_state, to_state)
        _make_deferred_idempotent(schema_editor, start)

    def database_backwards(self, app_label, schema_editor, from_state, to_state):
        model = from_state.apps.get_model(app_label, self.model_name)
        field = model._meta.get_field(self.name)
        if field.many_to_many:
            through_table = field.remote_field.through._meta.db_table
            if through_table not in _table_names(schema_editor):
                return
        else:
            table = model._meta.db_table
            if table not in _table_names(schema_editor) or field.column not in (
                _column_names(schema_editor, table)
            ):
                return
        super().database_backwards(app_label, schema_editor, from_state, to_state)


class GuardedAlterField(migrations.AlterField):
    """AlterField with idempotent deferred index SQL.

    Skips the database step for an M2M alter whose through table
    already exists (partially applied rename+alter), which otherwise
    crashes recreating the through table on SQLite.
    """

    def database_forwards(self, app_label, schema_editor, from_state, to_state):
        model = to_state.apps.get_model(app_label, self.model_name)
        field = model._meta.get_field(self.name)
        if field.many_to_many:
            through = field.remote_field.through._meta.db_table
            if through in _table_names(schema_editor):
                return
            _free_through_names(schema_editor, through)
        start = len(schema_editor.deferred_sql)
        super().database_forwards(app_label, schema_editor, from_state, to_state)
        _make_deferred_idempotent(schema_editor, start)


class GuardedCreateModel(migrations.CreateModel):
    """CreateModel that skips the DDL when the table already exists."""

    def database_forwards(self, app_label, schema_editor, from_state, to_state):
        model = to_state.apps.get_model(app_label, self.name)
        if model._meta.db_table in _table_names(schema_editor):
            return
        for field in model._meta.many_to_many:
            _free_through_names(
                schema_editor, field.remote_field.through._meta.db_table
            )
        start = len(schema_editor.deferred_sql)
        super().database_forwards(app_label, schema_editor, from_state, to_state)
        _make_deferred_idempotent(schema_editor, start)

    def database_backwards(self, app_label, schema_editor, from_state, to_state):
        model = from_state.apps.get_model(app_label, self.name)
        if model._meta.db_table not in _table_names(schema_editor):
            return
        super().database_backwards(app_label, schema_editor, from_state, to_state)


class GuardedAddIndex(migrations.AddIndex):
    """AddIndex that skips when an index/constraint of that name exists."""

    def database_forwards(self, app_label, schema_editor, from_state, to_state):
        table = _model_table(to_state, app_label, self.model_name)
        if table in _table_names(schema_editor) and (
            self.index.name in _constraint_names(schema_editor, table)
            or _referenced_columns_missing(
                schema_editor, table, self.index.fields, to_state,
                app_label, self.model_name,
            )
        ):
            return
        super().database_forwards(app_label, schema_editor, from_state, to_state)

    def database_backwards(self, app_label, schema_editor, from_state, to_state):
        table = _model_table(from_state, app_label, self.model_name)
        if table not in _table_names(schema_editor) or self.index.name not in (
            _constraint_names(schema_editor, table)
        ):
            return
        super().database_backwards(app_label, schema_editor, from_state, to_state)


class GuardedAddConstraint(migrations.AddConstraint):
    """AddConstraint that skips when a constraint of that name exists."""

    def database_forwards(self, app_label, schema_editor, from_state, to_state):
        table = _model_table(to_state, app_label, self.model_name)
        if table in _table_names(schema_editor) and (
            self.constraint.name in _constraint_names(schema_editor, table)
            or _referenced_columns_missing(
                schema_editor, table, getattr(self.constraint, "fields", None),
                to_state, app_label, self.model_name,
            )
        ):
            return
        super().database_forwards(app_label, schema_editor, from_state, to_state)

    def database_backwards(self, app_label, schema_editor, from_state, to_state):
        table = _model_table(from_state, app_label, self.model_name)
        if table not in _table_names(schema_editor) or self.constraint.name not in (
            _constraint_names(schema_editor, table)
        ):
            return
        super().database_backwards(app_label, schema_editor, from_state, to_state)


class GuardedRemoveIndex(migrations.RemoveIndex):
    """RemoveIndex that skips when the index is already gone."""

    def database_forwards(self, app_label, schema_editor, from_state, to_state):
        table = _model_table(from_state, app_label, self.model_name)
        if table not in _table_names(schema_editor) or self.name not in (
            _constraint_names(schema_editor, table)
        ):
            return
        super().database_forwards(app_label, schema_editor, from_state, to_state)

    def database_backwards(self, app_label, schema_editor, from_state, to_state):
        table = _model_table(to_state, app_label, self.model_name)
        if table in _table_names(schema_editor) and self.name in (
            _constraint_names(schema_editor, table)
        ):
            return
        super().database_backwards(app_label, schema_editor, from_state, to_state)


class GuardedRenameField(migrations.RenameField):
    """RenameField that skips when the rename already happened.

    Handles plain columns (old column gone, new column present),
    same-column renames (e.g. ``project_id`` -> ``project`` FK, where
    the DB column name does not change) and many-to-many renames
    (through table already renamed).
    """

    def _already_renamed(self, app_label, schema_editor, from_state, to_state):
        old_model = from_state.apps.get_model(app_label, self.model_name)
        new_model = to_state.apps.get_model(app_label, self.model_name)
        old_field = old_model._meta.get_field(self.old_name)
        new_field = new_model._meta.get_field(self.new_name)
        tables = _table_names(schema_editor)
        if old_field.many_to_many or new_field.many_to_many:
            old_through = old_field.remote_field.through._meta.db_table
            new_through = new_field.remote_field.through._meta.db_table
            # New through present means rename happened; old name may
            # exist again as the re-added field's through table.
            return old_through == new_through or new_through in tables
        if old_field.column == new_field.column:
            return True
        table = new_model._meta.db_table
        if table not in tables:
            return False
        columns = _column_names(schema_editor, table)
        # New column present means rename happened; old name may exist
        # again as a re-added field (category -> legacy_category,
        # then a new category).
        return new_field.column in columns

    def database_forwards(self, app_label, schema_editor, from_state, to_state):
        if self._already_renamed(app_label, schema_editor, from_state, to_state):
            return
        super().database_forwards(app_label, schema_editor, from_state, to_state)

    def database_backwards(self, app_label, schema_editor, from_state, to_state):
        # Backwards is a rename new -> old; reuse the check swapped.
        swapped = GuardedRenameField(
            model_name=self.model_name,
            old_name=self.new_name,
            new_name=self.old_name,
        )
        if swapped._already_renamed(app_label, schema_editor, to_state, from_state):
            return
        super().database_backwards(app_label, schema_editor, from_state, to_state)
