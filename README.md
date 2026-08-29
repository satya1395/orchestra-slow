# orchestra-slow

A deliberately slow dbt project, used to exercise Orchestra's cancellation
flow and in-flight run states.

**Purpose:** give a run something to be "in progress" against for long
enough to click cancel, watch a live log tail, or poll run status, without
waiting on a real warehouse workload to do it.

**Expected duration:** `dbt build` takes roughly **2.5 to 3 minutes**
end-to-end (a bit more inside a container, for image/setup overhead). Left
alone, it always finishes and succeeds.

## Which model sleeps

All of the runtime lives in one model: **`models/the_slow_model.sql`**. It
selects from the (instant) `stg_widgets` model and does nothing but
`pg_sleep(150)` — 150 seconds, wrapped so it turns into a usable column value
in a `select`:

```sql
select
    widget_id,
    (select pg_sleep(150)) is null as slept
from {{ ref('stg_widgets') }}
```

`pg_sleep()` returns `void`, which a bare `select pg_sleep(150)` can't put in
a materialized table column. Wrapping it as a scalar subquery and testing
`is null` turns it into a concrete, non-null boolean — Postgres evaluates
`void IS NULL` as `false`, not null, so `slept` is always `false` and the
`not_null` test on it always passes. This was verified locally against
Postgres 14, both as a bare `select` and as the `create table as select`
that dbt's `table` materialization actually runs, before being written here.

Everything else in this project is instant:

- One seed (`seeds/widgets.csv`, five rows).
- One trivial model (`models/stg_widgets.sql`), a rename off the seed.
- A handful of `unique`/`not_null` tests, cheap by design so the project's
  entire cost sits inside `the_slow_model`, not in test execution.

```
widgets (seed) ─→ stg_widgets ─→ the_slow_model
```

## Why the rest is boring on purpose

Same design philosophy as `orchestra-smoke` and `orchestra-fail`:

- **No `packages.yml`.** A dependency's `require-dbt-version` is resolved
  from the dbt hub at `dbt deps` time, so a project with dependencies can
  start failing on a commit that never changed — noise this project doesn't
  want mixed into a cancellation test.
- **No `require-dbt-version`.** A runner image upgrade cannot strand it.
- **No sources.** The seed brings its own data, so this builds against a
  completely empty database.
- **Postgres-only.** `pg_sleep` is Postgres-specific, which is fine here —
  Postgres is the only adapter this fixture needs to support, and it is
  documented as such rather than pretending otherwise with plain ANSI SQL.

## Changing the sleep duration

If a different in-flight window is needed, change the `150` in
`models/the_slow_model.sql` (seconds) and update the durations quoted above
and in `models/schema.yml`'s description to match.
