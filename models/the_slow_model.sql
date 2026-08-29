-- THE model this whole project exists to build. Everything else here is
-- instant; this one deliberately spends ~150 seconds (2.5 minutes) so a run
-- of `dbt build` stays in-flight long enough to test cancellation and
-- in-flight run states in Orchestra.
--
-- pg_sleep() returns void, not a value a `select` can put in a column
-- directly, and dbt needs a real table with rows out the other end. Wrapping
-- it as a scalar subquery and testing `is null` turns the void into a
-- concrete, non-null boolean (void IS NULL evaluates to false, not null) —
-- verified locally against Postgres 14 before writing this, both as a bare
-- SELECT and as a CREATE TABLE AS SELECT, which is what dbt's `table`
-- materialization runs.
--
-- Depends on stg_widgets only so the DAG has a real edge for Orchestra to
-- show as "in progress" while this node runs.
select
    widget_id,
    (select pg_sleep(150)) is null as slept
from {{ ref('stg_widgets') }}
