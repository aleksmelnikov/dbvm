[Back to section](README.md) · [Home](../../README.md)

# DML

Data Manipulation Language statements insert, modify, delete, and move rows, and
also operate on queue messages. DBVM DML consists of `INSERT`, `UPDATE`, `DELETE`,
`MOVE`, `MERGE`, `ENQUEUE`, and `DEQUEUE`. `SELECT` is documented separately in
the [SELECT](select.md) section.

## Contents

- [1. General rules](#1-general-rules)
    - [1.1. Transactions and atomicity](#11-transactions-and-atomicity)
    - [1.2. Tables, views, aliases, and partitions](#12-tables-views-aliases-and-partitions)
    - [1.3. Privileges](#13-privileges)
    - [1.4. Constraints, triggers, and default values](#14-constraints-triggers-and-default-values)
    - [1.5. Optimizer hints](#15-optimizer-hints)
    - [1.6. RETURNING and BULK COLLECT](#16-returning-and-bulk-collect)
    - [1.7. LIMIT](#17-limit)
    - [1.8. NOWAIT and WAIT](#18-nowait-and-wait)
- [2. INSERT](#2-insert)
    - [2.1. Syntax](#21-syntax)
    - [2.2. VALUES and DEFAULT VALUES](#22-values-and-default-values)
    - [2.3. INSERT SELECT](#23-insert-select)
    - [2.4. INSERT ALL](#24-insert-all)
    - [2.5. PSM records in VALUES](#25-psm-records-in-values)
    - [2.6. Restrictions and examples](#26-restrictions-and-examples)
- [3. UPDATE](#3-update)
    - [3.1. Syntax](#31-syntax)
    - [3.2. SET assignments](#32-set-assignments)
    - [3.3. Joins and multi-table UPDATE](#33-joins-and-multi-table-update)
    - [3.4. SET ROW in PSM](#34-set-row-in-psm)
    - [3.5. Restrictions and examples](#35-restrictions-and-examples)
- [4. DELETE](#4-delete)
    - [4.1. Four forms](#41-four-forms)
    - [4.2. Restrictions and examples](#42-restrictions-and-examples)
- [5. MOVE](#5-move)
- [6. MERGE](#6-merge)
- [7. ENQUEUE](#7-enqueue)
- [8. DEQUEUE and message retrieval](#8-dequeue-and-message-retrieval)
- [9. Internal shard forms](#9-internal-shard-forms)
- [10. Errors](#10-errors)
- [11. Open issues](#11-open-issues)

## 1. General rules

### 1.1. Transactions and atomicity

DML runs within the current transaction. With `AUTOCOMMIT = TRUE`, each successful
statement is committed separately. With `AUTOCOMMIT = FALSE`, an explicit `COMMIT`
is required. `ROLLBACK` cancels uncommitted changes. See
[DCL — COMMIT and ROLLBACK](dcl.md#42-commit-and-rollback) for details.

A DML statement is atomic: an error while processing one row cancels all changes
made by that statement. For example, a multi-row `INSERT` that fails on a unique
or check constraint does not leave the rows already inserted by that statement.
Likewise, `MOVE` does not delete a source row if inserting the corresponding row
into the target fails.

`INSERT`, `UPDATE`, `DELETE`, `MOVE`, and `MERGE` automatically acquire a
`ROW EXCLUSIVE` (`IX`) table lock; direct-path `INSERT ... SELECT` uses
`SHARE ROW EXCLUSIVE` (`SIX`). `SELECT ... FOR UPDATE` locks the selected rows.
Table and row locks are held until `COMMIT` or `ROLLBACK`.

`INSERT`, `UPDATE`, and `DELETE` are prohibited in a `READ ONLY` transaction.
DML on a `WITH READ ONLY` view, a `READ ONLY` table or partition, or a system
object that prohibits writes fails.

### 1.2. Tables, views, aliases, and partitions

A table reference in DML has one of the following forms:

```sql
[schema.]table [PARTITION (partition)] [AS alias]
(select_statement) [AS alias]
```

- If the schema is omitted, the object is looked up in the current user's schema.
- Object and column names are limited to 128 bytes. A queue name is limited to
  116 bytes because a sequence suffix is added to it.
- Unquoted names are converted to upper case; quoting rules are described in
  [DDL](ddl.md).
- `PARTITION (partition)` selects one partition of a partitioned table. For
  `VALUES`, type conversion follows DBVM rules; type compatibility is described
  in [Data types](data-types.md).
- A target column cannot be a hidden function-index column. The server computes
  such columns itself.
- Synonyms are resolved when looking up a table, view, or queue.

A view can be a DML target if it is updatable or has an enabled row-level
`INSTEAD OF` trigger for the required event. Without `INSTEAD OF`, every modified
column must map to a key-preserved column of one base table; all modified columns
of one view must map to the same base table. Otherwise, `ERR-313A4` or `ERR-313A5`
is returned.

`MOVE` and `MERGE` do not accept a view as their target table. A queue cannot be
modified with ordinary `INSERT`, `UPDATE`, or `MOVE`: use `ENQUEUE`, `DEQUEUE`,
and, when deletion is enabled, `DELETE`. Fixed/dump tables, performance views,
dictionary tables, index tables, and recycle bin objects do not allow DML.

### 1.3. Privileges

The server checks owner privileges, direct grants to the user, grants to the
user's roles, `PUBLIC`, `... ANY TABLE` system privileges, and the
`ALL PRIVILEGES` record. `SYS`, `SYSTEM_`, and the object owner pass the object
privilege check without a separate grant.

| Operation | Requirement |
|---|---|
| `INSERT` | `INSERT` on the target; `SELECT` on tables and sequences used in expressions and the source |
| `UPDATE` | `UPDATE` on each modified table; `SELECT` on other tables and sequences used in expressions |
| `DELETE` | `DELETE` on each deleted table; `SELECT` on other tables and sequences used in conditions |
| `MOVE` | `INSERT` on the target and `DELETE` on the source |
| `MERGE` | `SELECT` on both target and source; `UPDATE`, `INSERT`, and `DELETE` on the target for the actions that are present |
| `ENQUEUE` | `INSERT` on the queue |
| `DEQUEUE` | `SELECT` on the queue |
| Direct `DELETE` from a queue | `DELETE` on the queue and `ALTER QUEUE ... DELETE ON` |
| `SELECT ... FOR UPDATE` | `SELECT` on the source table |

DML through a view requires the corresponding privileges on its base tables.
Even with an object or system grant, DML on a `SYSTEM_` meta-table is allowed only
to `SYSTEM_` (except `SYS_DN_USERS_`, to which this check does not apply);
otherwise, `ERR-311BF` is returned. `SYS` passes only the general object check.

### 1.4. Constraints, triggers, and default values

During insert and update, the server applies:

- `NOT NULL`, `CHECK`, `PRIMARY KEY`, `UNIQUE`, and `LOCAL UNIQUE` constraints;
- foreign keys, including `ON DELETE CASCADE` and `ON DELETE SET NULL`;
- conversion of values to column types;
- automatic maintenance of target-table indexes;
- statement-level and row-level triggers, including `INSTEAD OF` triggers;
- partitioning and row-movement rules;
- table and partition access modes: `READ WRITE`, `READ ONLY`, `READ APPEND`;
- replication and sharding restrictions.

If a column is omitted from an insert list or is assigned `DEFAULT`, its default
value is used. If no default exists, `NULL` is inserted. For a `TIMESTAMP` column,
the server inserts the current system time. An explicit `DEFAULT` for `TIMESTAMP`
is prohibited when creating a table, but `DEFAULT` in DML is allowed for such a
column.

Changing a partition key is allowed only when row movement is enabled
(`ENABLE ROW MOVEMENT`); otherwise, `ERR-3128A` is returned. Naming a partition in
a statement does not bypass the check that the value satisfies its condition.

`READ ONLY` mode prohibits writes. `READ APPEND` mode allows inserts but prohibits
updates and deletes of existing rows.

Updating a replicated table's primary key is prohibited (`ERR-31055`). Updating a
shard key is also prohibited. Multi-table `UPDATE` cannot modify compressed
columns.

Direct insert and delete into a materialized view's storage is allowed only with
the `REFRESH_MVIEW` hint; without it, `ERR-31375` is returned. Updating materialized
view storage is not supported.

### 1.5. Optimizer hints

Hints are written immediately after the statement keyword:

```sql
INSERT /*+ APPEND */ INTO ...
UPDATE /*+ FULL(t) */ t SET ...
DELETE /*+ INDEX(t, i1) */ FROM t ...
MOVE /*+ PARALLEL(4) */ INTO ... FROM ...
MERGE /*+ LEADING(t, s) */ INTO ... USING ...
ENQUEUE /*+ NO_PLAN_CACHE */ INTO ...
DEQUEUE /*+ KEEP_PLAN */ message FROM ...
```

Multiple hints are separated by spaces. Hints affect the plan, not DML semantics.
Whether a particular hint applies depends on the operation's plan. If hints cannot
be parsed, they are ignored and the statement runs without them. The `+` sign must
appear immediately after `/*`, with no space.

#### DML hints

| Hint | Behavior |
|---|---|
| `/*+ APPEND */`<br>`/*+ ALTI_APPEND */` | Requests direct-path `INSERT ... SELECT` for a disk table. If the table has indexes, triggers, foreign keys, `CHECK` constraints, replication, or LOB columns, the server silently uses ordinary insert. Direct-path is not used for memory tables or `INSERT ... VALUES`. |
| `/*+ REFRESH_MVIEW */`<br>`/*+ ALTI_REFRESH_MVIEW */` | Allows direct `INSERT` and `DELETE` into materialized view storage. |
| `/*+ DISABLE_INSERT_TRIGGER */`<br>`/*+ ALTI_DISABLE_INSERT_TRIGGER */` | Suppresses row-level `INSERT` triggers. Statement-level triggers and `INSTEAD OF` triggers are not suppressed. |
| `/*+ WITHOUT_RETRY */`<br>`/*+ ALTI_WITHOUT_RETRY */` | Disables automatic retry of `UPDATE`, `DELETE`, and `MOVE` on a row conflict. Behavior without the hint depends on `__DML_WITHOUT_RETRY_ENABLE` (default `0`). |
| `/*+ NO_PLAN_CACHE */`<br>`/*+ ALTI_NO_PLAN_CACHE */` | Does not place the plan in the cache. |
| `/*+ KEEP_PLAN */`<br>`/*+ ALTI_KEEP_PLAN */` | Keeps the plan and does not rebuild it when statistics change; works for direct execute and prepare/execute. |
| `/*+ PLAN_CACHE_KEEP */`<br>`/*+ ALTI_PLAN_CACHE_KEEP */` | Records the plan in the cache. |

Direct-path insert statistics are available in the `V$DIRECT_PATH_INSERT`
performance view.

#### Parameterless hints

| Hint | Behavior |
|---|---|
| `/*+ COST */`<br>`/*+ ALTI_COST */` | Builds the lowest-cost plan. |
| `/*+ RULE */`<br>`/*+ ALTI_RULE */` | Builds a rule-based plan without cost optimization. |
| `/*+ PUSH_PROJECTION */`<br>`/*+ ALTI_PUSH_PROJECTION */` | Selects value materialization for push projection. |
| `/*+ NO_PUSH_PROJECTION */`<br>`/*+ ALTI_NO_PUSH_PROJECTION */` | Selects RID materialization and disables push projection. |
| `/*+ CNF */`<br>`/*+ ALTI_CNF */` | Normalizes `WHERE` predicates into conjunctive normal form. |
| `/*+ NO_EXPAND */`<br>`/*+ ALTI_NO_EXPAND */` | Equivalent to `CNF`. |
| `/*+ DNF */`<br>`/*+ ALTI_DNF */` | Normalizes `WHERE` predicates into disjunctive normal form. |
| `/*+ USE_CONCAT */`<br>`/*+ ALTI_USE_CONCAT */` | Equivalent to `DNF`. |
| `/*+ ORDERED */`<br>`/*+ ALTI_ORDERED */` | Preserves the join order from `FROM`. |
| `/*+ TEMP_TBS_MEMORY */`<br>`/*+ ALTI_TEMP_TBS_MEMORY */` | Stores intermediate results in memory temporary space. |
| `/*+ TEMP_TBS_DISK */`<br>`/*+ ALTI_TEMP_TBS_DISK */` | Stores intermediate results in disk temporary space. |
| `/*+ GROUP_HASH */`<br>`/*+ ALTI_GROUP_HASH */` | Uses hash for `GROUP BY`. |
| `/*+ GROUP_SORT */`<br>`/*+ ALTI_GROUP_SORT */` | Uses sorting for `GROUP BY`. |
| `/*+ DISTINCT_HASH */`<br>`/*+ ALTI_DISTINCT_HASH */` | Uses hash for duplicate elimination. |
| `/*+ DISTINCT_SORT */`<br>`/*+ ALTI_DISTINCT_SORT */` | Uses sorting for duplicate elimination. |
| `/*+ MATERIALIZE */`<br>`/*+ ALTI_MATERIALIZE */` | Requires view materialization. |
| `/*+ NO_MATERIALIZE */`<br>`/*+ ALTI_NO_MATERIALIZE */` | Prohibits view materialization. |
| `/*+ COMPACT_MATERIALIZE */`<br>`/*+ ALTI_COMPACT_MATERIALIZE */` | Selects compact view materialization (`COMPACT WITH`). |
| `/*+ GROUPING_SETS_MATERIALIZE */`<br>`/*+ ALTI_GROUPING_SETS_MATERIALIZE */` | Materializes a view for `GROUPING SETS` optimization. |
| `/*+ UNNEST */`<br>`/*+ ALTI_UNNEST */` | Requires subquery unnesting. |
| `/*+ NO_UNNEST */`<br>`/*+ ALTI_NO_UNNEST */` | Prohibits subquery unnesting. |
| `/*+ NL_SJ */`<br>`/*+ ALTI_NL_SJ */` | Requires a nested loop semi-join for an unnested subquery. |
| `/*+ HASH_SJ */`<br>`/*+ ALTI_HASH_SJ */` | Requires a hash semi-join for an unnested subquery. |
| `/*+ MERGE_SJ */`<br>`/*+ ALTI_MERGE_SJ */` | Requires a merge semi-join for an unnested subquery. |
| `/*+ SORT_SJ */`<br>`/*+ ALTI_SORT_SJ */` | Requires a sort semi-join for an unnested subquery. |
| `/*+ NL_AJ */`<br>`/*+ ALTI_NL_AJ */` | Requires a nested loop anti-join for an unnested subquery. |
| `/*+ HASH_AJ */`<br>`/*+ ALTI_HASH_AJ */` | Requires a hash anti-join for an unnested subquery. |
| `/*+ MERGE_AJ */`<br>`/*+ ALTI_MERGE_AJ */` | Requires a merge anti-join for an unnested subquery. |
| `/*+ SORT_AJ */`<br>`/*+ ALTI_SORT_AJ */` | Requires a sort anti-join for an unnested subquery. |
| `/*+ INVERSE_JOIN */`<br>`/*+ ALTI_INVERSE_JOIN */` | Allows inverse join for semi/anti joins. |
| `/*+ NO_INVERSE_JOIN */`<br>`/*+ ALTI_NO_INVERSE_JOIN */` | Prohibits inverse join for semi/anti joins. |
| `/*+ NO_TRANSITIVE_PRED */`<br>`/*+ ALTI_NO_TRANSITIVE_PRED */` | Prohibits transitive predicate transformation. |
| `/*+ EXEC_FAST */`<br>`/*+ ALTI_EXEC_FAST */` | Allows simple query even when `EXECUTOR_FAST_SIMPLE_QUERY` is disabled. |
| `/*+ NO_EXEC_FAST */`<br>`/*+ ALTI_NO_EXEC_FAST */` | Prohibits simple query. |
| `/*+ HIGH_PRECISION */`<br>`/*+ ALTI_HIGH_PRECISION */` | Enables higher-precision arithmetic using float. |
| `/*+ HIGH_PERFORMANCE */`<br>`/*+ ALTI_HIGH_PERFORMANCE */` | Enables `PERFORMANCE_LEVEL1` arithmetic mode. |
| `/*+ HIGH_PERFORMANCE_LEVEL1 */`<br>`/*+ ALTI_HIGH_PERFORMANCE_LEVEL1 */` | Equivalent to `HIGH_PERFORMANCE`. |
| `/*+ HIGH_PERFORMANCE_LEVEL2 */`<br>`/*+ ALTI_HIGH_PERFORMANCE_LEVEL2 */` | Enables `PERFORMANCE_LEVEL2` arithmetic mode. |
| `/*+ PARTIAL_CSE */`<br>`/*+ ALTI_PARTIAL_CSE */` | Enables partial common subexpression elimination. |
| `/*+ RESULT_CACHE */`<br>`/*+ ALTI_RESULT_CACHE */` | Allows intermediate result caching. |
| `/*+ NO_RESULT_CACHE */`<br>`/*+ ALTI_NO_RESULT_CACHE */` | Prohibits result caching. |
| `/*+ TOP_RESULT_CACHE */`<br>`/*+ ALTI_TOP_RESULT_CACHE */` | Enables final result caching. |
| `/*+ DELAY */`<br>`/*+ ALTI_DELAY */` | Defers hierarchy, sort, window, group, set, and distinct execution until rows are fetched. |
| `/*+ NO_DELAY */`<br>`/*+ ALTI_NO_DELAY */` | Disables delayed execution. |
| `/*+ SERIAL_FILTER */`<br>`/*+ ALTI_SERIAL_FILTER */` | Enables serial execute mode even when `SERIAL_EXECUTE_MODE` is disabled. |
| `/*+ NO_SERIAL_FILTER */`<br>`/*+ ALTI_NO_SERIAL_FILTER */` | Prohibits serial execute mode. |

#### Table and index access

| Hint | Behavior |
|---|---|
| `/*+ FULL(table) */` | Requires a full table scan. |
| `/*+ FULL SCAN(table) */` | Requires a full table scan. |
| `/*+ ALTI_FULL(table) */` | Equivalent to `FULL (table)`. |
| `/*+ ALTI_FULL_SCAN(table) */` | Equivalent to `FULL SCAN (table)`. |
| `/*+ PARTIAL FULL SCAN(table, count, id) */` | Specifies a partial full table scan. |
| `/*+ ALTI_PARTIAL_FULL_SCAN(table, count, id) */` | Equivalent to `PARTIAL FULL SCAN`. |
| `/*+ INDEX(table [, index ...]) */` | Requires an index scan; without an index list, the optimizer chooses the index. |
| `/*+ ALTI_INDEX(table [, index ...]) */` | Equivalent to `INDEX`. |
| `/*+ INDEX ASC(table [, index ...]) */` | Requires an ascending index scan. |
| `/*+ INDEX_ASC(table [, index ...]) */` | Equivalent to `INDEX ASC`. |
| `/*+ ALTI_INDEX_ASC(table [, index ...]) */` | Equivalent to `INDEX ASC`. |
| `/*+ INDEX DESC(table [, index ...]) */` | Requires a descending index scan. |
| `/*+ INDEX_DESC(table [, index ...]) */` | Equivalent to `INDEX DESC`. |
| `/*+ ALTI_INDEX_DESC(table [, index ...]) */` | Equivalent to `INDEX DESC`. |
| `/*+ NO INDEX(table [, index ...]) */` | Prohibits index access to the table or listed indexes. |
| `/*+ NO_INDEX(table [, index ...]) */` | Equivalent to `NO INDEX`. |
| `/*+ ALTI_NO_INDEX(table [, index ...]) */` | Equivalent to `NO INDEX`. |

Table and index names in hints are not quoted. Commas between table names, index
names, and integer parameters may be omitted.

#### Parallelism

| Hint | Behavior |
|---|---|
| `/*+ PARALLEL(table, degree) */` | Sets the degree of parallelism for the specified table. |
| `/*+ PARALLEL(degree) */` | Sets the query's degree of parallelism. |
| `/*+ ALTI_PARALLEL(table, degree) */` | Equivalent to `PARALLEL (table, degree)`. |
| `/*+ ALTI_PARALLEL(degree) */` | Equivalent to `PARALLEL (degree)`. |
| `/*+ NOPARALLEL */`<br>`/*+ NOPARALLEL(table) */` | Disables parallelism for the query or specified table. |
| `/*+ NO_PARALLEL */`<br>`/*+ NO_PARALLEL(table) */` | Equivalent to `NOPARALLEL`. |
| `/*+ ALTI_NOPARALLEL */`<br>`/*+ ALTI_NOPARALLEL(table) */` | Equivalent to `NOPARALLEL`. |
| `/*+ ALTI_NO_PARALLEL */`<br>`/*+ ALTI_NO_PARALLEL(table) */` | Equivalent to `NO_PARALLEL`. |

#### Joins

| Hint | Behavior |
|---|---|
| `/*+ USE_NL(table [, table ...]) */`<br>`/*+ ALTI_USE_NL(table [, table ...]) */` | Requires a nested loop join. |
| `/*+ USE_FULL_NL(table [, table ...]) */`<br>`/*+ ALTI_USE_FULL_NL(table [, table ...]) */` | Requires a full nested loop join. |
| `/*+ USE_FULL_STORE_NL(table [, table ...]) */`<br>`/*+ ALTI_USE_FULL_STORE_NL(table [, table ...]) */` | Requires a full store nested loop join. |
| `/*+ USE_INDEX_NL(table [, table ...]) */`<br>`/*+ ALTI_USE_INDEX_NL(table [, table ...]) */` | Requires an index nested loop join. |
| `/*+ USE_ANTI(table [, table ...]) */`<br>`/*+ ALTI_USE_ANTI(table [, table ...]) */` | Uses an anti outer join for `FULL OUTER JOIN`. |
| `/*+ USE_HASH(table [, table ...]) */`<br>`/*+ ALTI_USE_HASH(table [, table ...]) */` | Requires a hash join; without a join predicate, a nested loop join is used. |
| `/*+ USE_ONE_PASS_HASH(table [, table ...]) */`<br>`/*+ ALTI_USE_ONE_PASS_HASH(table [, table ...]) */` | Requires a one-pass hash join. |
| `/*+ USE_TWO_PASS_HASH(table [, table ...] [, temp_table_count]) */`<br>`/*+ ALTI_USE_TWO_PASS_HASH(table [, table ...] [, temp_table_count]) */` | Requires a two-pass hash join; a temporary-table count may be specified. |
| `/*+ USE_INVERSE_HASH(table [, table ...]) */`<br>`/*+ ALTI_USE_INVERSE_HASH(table [, table ...]) */` | Requires an inverse hash join. |
| `/*+ USE_SORT(table [, table ...]) */`<br>`/*+ ALTI_USE_SORT(table [, table ...]) */` | Requires a sort join; without a sort predicate, a nested loop join is used. |
| `/*+ USE_ONE_PASS_SORT(table [, table ...]) */`<br>`/*+ ALTI_USE_ONE_PASS_SORT(table [, table ...]) */` | Requires a one-pass sort join. |
| `/*+ USE_TWO_PASS_SORT(table [, table ...] [, temp_table_count]) */`<br>`/*+ ALTI_USE_TWO_PASS_SORT(table [, table ...] [, temp_table_count]) */` | Requires a two-pass sort join; a temporary-table count may be specified. |
| `/*+ USE_MERGE(table [, table ...]) */`<br>`/*+ ALTI_USE_MERGE(table [, table ...]) */` | Requires a sort merge join; without a sort predicate, a nested loop join is used. |
| `/*+ NO_USE_NL(table [, table ...]) */`<br>`/*+ ALTI_NO_USE_NL(table [, table ...]) */` | Excludes nested loop join. |
| `/*+ NO_USE_HASH(table [, table ...]) */`<br>`/*+ ALTI_NO_USE_HASH(table [, table ...]) */` | Excludes hash join. |
| `/*+ NO_USE_SORT(table [, table ...]) */`<br>`/*+ ALTI_NO_USE_SORT(table [, table ...]) */` | Excludes sort join. |
| `/*+ NO_USE_MERGE(table [, table ...]) */`<br>`/*+ ALTI_NO_USE_MERGE(table [, table ...]) */` | Excludes sort merge join. |

#### Views

| Hint | Behavior |
|---|---|
| `/*+ PUSH_SELECT_VIEW(view) */`<br>`/*+ ALTI_PUSH_SELECT_VIEW(view) */` | Pushes an outer `WHERE` predicate into the view. |
| `/*+ NO_PUSH_SELECT_VIEW(view) */`<br>`/*+ ALTI_NO_PUSH_SELECT_VIEW(view) */` | Prohibits pushing an outer `WHERE` predicate into the view. |
| `/*+ PUSH_PRED(view) */`<br>`/*+ ALTI_PUSH_PRED(view) */` | Pushes a predicate into the view. |
| `/*+ NO_MERGE */`<br>`/*+ ALTI_NO_MERGE */` | Prohibits merging the main query and inline view. |
| `/*+ NO_MERGE(view) */`<br>`/*+ ALTI_NO_MERGE(view) */` | Prohibits merging the specified view. |
| `/*+ KEY_PRESERVED_TABLE(table [, table ...]) */`<br>`/*+ ALTI_KEY_PRESERVED_TABLE(table [, table ...]) */` | Tells the optimizer to treat the tables as key-preserved. |
| `/*+ LEADING(table [, table ...]) */`<br>`/*+ ALTI_LEADING(table [, table ...]) */` | Joins the specified tables first, in the given order. |

#### Numeric parameters

| Hint | Behavior |
|---|---|
| `/*+ ST_OBJECT_BUFFER_SIZE(n) */`<br>`/*+ ALTI_ST_OBJECT_BUFFER_SIZE(n) */` | Sets the spatial object buffer size: 32,000 to 104,857,600. |
| `/*+ ST_ALLOW_INVALID_OBJECT(n) */`<br>`/*+ ALTI_ST_ALLOW_INVALID_OBJECT(n) */` | The form is parsed, but the current build does not change behavior; use the `ST_ALLOW_INVALID_OBJECT` property. |
| `/*+ FIRST_ROWS(n) */`<br>`/*+ ALTI_FIRST_ROWS(n) */` | Builds a plan to return the first `n` rows efficiently: 1 to `4294967295`. |
| `/*+ HASH BUCKET COUNT(n) */` | Sets the hash bucket count for hash and distinct: 1 to 102,400,000. |
| `/*+ GROUP BUCKET COUNT(n) */` | Sets the hash bucket count for grouping and aggregation: 1 to 102,400,000. |
| `/*+ SET BUCKET COUNT(n) */` | Sets the hash bucket count for set operations: 1 to 102,400,000. |
| `/*+ ALTI_HASH_BUCKET_COUNT(n) */` | Equivalent to `HASH BUCKET COUNT`. |
| `/*+ ALTI_GROUP_BUCKET_COUNT(n) */` | Equivalent to `GROUP BUCKET COUNT`. |
| `/*+ ALTI_SET_BUCKET_COUNT(n) */` | Equivalent to `SET BUCKET COUNT`. |

Numeric arguments must be integer literals.

### 1.6. RETURNING and BULK COLLECT

Single-table `INSERT ... VALUES`, `INSERT DEFAULT VALUES`, `UPDATE`, and `DELETE`
support:

```sql
RETURNING expression [, ...] [BULK COLLECT] INTO variable [, ...]
```

`RETURN` is a synonym for `RETURNING`. Expressions are evaluated against the new
row for `INSERT` and `UPDATE`, and against the deleted row for `DELETE`. Variables
are host variables (`:name` or `?`) or PSM variables. Their types must be compatible
with the expression types. The number of expressions and variables must match.
The exception is one record/row-type variable: its field count must match the
expression count. Expression aliases are not allowed in `RETURNING`.

Value lists, subqueries, sequences, and direct LOB column retrieval outside PSM
are prohibited in `RETURNING` expressions. Aggregate functions are not allowed.
`INSERT RETURNING` on an encrypted column is prohibited; `UPDATE` and `DELETE`
return the decrypted value.

- Without `BULK COLLECT`, when multiple rows are processed, the variables receive
  the values of the last processed row. Without `ORDER BY`, processing order is
  not guaranteed.
- `BULK COLLECT` collects values from all processed rows into PSM associative
  arrays. An array can contain primitive values or records.
- If no rows are processed, output variables remain unchanged.

`RETURNING` is not supported for `INSERT ... SELECT`, `INSERT ALL`, multi-table
`UPDATE`/`DELETE`, `MOVE`, `MERGE`, `ENQUEUE`, or `DEQUEUE`. `DEQUEUE` uses the
ordinary `INTO` list rather than `RETURNING`.

### 1.7. LIMIT

Single-table `UPDATE`, `DELETE`, `MOVE`, and the `UPDATE` action inside `MERGE`
support:

```sql
LIMIT count
LIMIT offset, count
LIMIT count OFFSET offset
LIMIT FOR SHARD count
```

`LIMIT FOR SHARD` is an internal shard-executor form.

- `count` is the number of rows to process; zero is allowed.
- `offset` is the number of rows skipped before processing; it must be greater
  than zero.
- Positions are numbered from one in the plan's scan order.
- Values are converted to `BIGINT`; negative constants are prohibited.
- Literals, host variables, PSM variables, and expressions without sequences or
  subqueries are allowed.
- `UPDATE`, `DELETE`, and `MOVE` have no `ORDER BY`, so row selection with `LIMIT`
  and `OFFSET` is nondeterministic.
- Multi-table `UPDATE`/`DELETE` do not support `LIMIT`.

### 1.8. NOWAIT and WAIT

The wait clause has the following form:

```sql
NOWAIT
WAIT n
WAIT n SEC | SECOND
WAIT n MSEC | MILLISECOND
WAIT n USEC | MICROSECOND
```

Without a unit, `n` is measured in seconds. `NOWAIT` prohibits waiting. If the
clause is omitted, waiting for a lock or message is unlimited. `WAIT` accepts an
integer literal.

DML uses this clause in `INSERT ... VALUES`, `INSERT DEFAULT VALUES`,
`INSERT ... FOR UPDATE`, `SELECT ... FOR UPDATE`, and `DEQUEUE`. Ordinary `UPDATE`,
`DELETE`, `MOVE`, and `MERGE` have no separate `WAIT`/`NOWAIT` clause. `FOR UPDATE`
and `FOR MOVE AND DELETE` apply only to the main query, not to a subquery.

## 2. INSERT

### 2.1. Syntax

```sql
INSERT [/*+ hints */] INTO dml_table_reference [AS alias]
{
    DEFAULT VALUES
  | [(column [, ...])] VALUES (expression | DEFAULT [, ...])
        [, (expression | DEFAULT [, ...]) ...]
  | VALUES psm_record_variable
  | [(column [, ...])] select_statement [FOR UPDATE [wait_clause]]
}
[RETURNING expression [, ...] [BULK COLLECT] INTO variable [, ...]]
[wait_clause];
```

`RETURNING` and the final `wait_clause` are allowed only for `DEFAULT VALUES`,
`VALUES`, and PSM records. `INSERT ... SELECT` uses an optional `FOR UPDATE`
instead.

### 2.2. VALUES and DEFAULT VALUES

`DEFAULT VALUES` inserts one row using the default values of all columns. A column
list is not allowed with this form.

In `VALUES`:

- the column list is optional; without it, values correspond to all visible table
  columns in definition order;
- each row must contain exactly as many values as there are columns in the list;
  otherwise, `ERR-31053` or `ERR-31054` is returned;
- `DEFAULT` is equivalent to omitting the column: the default value or `NULL` is
  inserted;
- the multi-row form inserts all rows in one statement;
- repeating a column in the list is prohibited (`ERR-31007`);
- expressions can contain constants, columns, functions, sequences, and scalar
  subqueries; aggregate functions directly in `VALUES` are prohibited.

```sql
INSERT INTO employees DEFAULT VALUES;
INSERT INTO employees(eno, name, dept) VALUES (10, 'Ivan', DEFAULT);
INSERT INTO employees(eno, name) VALUES (11, 'Anna'), (12, 'Boris');
```

### 2.3. INSERT SELECT

`INSERT ... SELECT` inserts a query result. The source and target can be the same
table. The number of `SELECT` expressions must match the number of target columns;
values are converted to the target types.

```sql
INSERT INTO archive(eno, hiredate)
SELECT eno, hiredate FROM employees WHERE retired = 1;

INSERT INTO employees(eno, name)
WITH src AS (SELECT 20 AS id, 'Petr' AS name FROM dual)
SELECT id, name FROM src;
```

The optional `FOR UPDATE` locks selected source rows until the transaction ends.
`SELECT FOR UPDATE` restrictions apply: `DISTINCT`, joins, `GROUP BY`, `HAVING`,
aggregates, and set operators are prohibited. `FOR MOVE AND DELETE` is intended
for transferring queue messages; its behavior on an ordinary table has a defect,
described in [Open issues](#11-open-issues).

### 2.4. INSERT ALL

`INSERT ALL` inserts each row of the `SELECT` result into every specified table.
There is no conditional `WHEN` routing: the only supported form is `ALL`.

```sql
INSERT /*+ APPEND */ ALL
    INTO sales_history(eno, hiredate, salary)
        VALUES (src_id, join_date, sal)
    INTO dept_history(eno, dept_id, change_date)
        VALUES (src_id, dept_id, SYSDATE)
SELECT eno AS src_id, join_date, sal, dno AS dept_id
FROM employees;
```

Each `INTO` element contains one table, an optional column list, and one value
list. A target-table alias is not allowed in this form. `VALUES` expressions can
refer to `SELECT` columns; expressions should be aliased in the `SELECT` list. The
returned row count is the sum of rows inserted into all tables.

Restrictions:

- the target cannot be a queue;
- `RETURNING` and `WAIT` are not supported;
- a scalar subquery in the values of the first `INTO` element is not supported
  (`ERR-31185`);
- an optional `FOR UPDATE` is allowed after `SELECT`.

### 2.5. PSM records in VALUES

In PSM, a record/row-type variable or an associative-array record element can be
used instead of an expression list:

```sql
INSERT INTO employees VALUES employee_rec;
```

A column list is not allowed with this form. The number and order of record fields
must match the table columns. This form is not allowed outside PSM.

### 2.6. Restrictions and examples

- The target can be a table, updatable view, or inline view.
- For a partition, the key value must satisfy its condition (`ERR-3128A`).
- A queue accepts messages only through `ENQUEUE` (`ERR-31220`).
- Materialized view storage requires `REFRESH_MVIEW`.
- `APPEND` applies to `INSERT ... SELECT`, not `VALUES`.
- A unique violation returns `ERR-11058`, `NOT NULL` returns `ERR-31056` or
  `ERR-31074`, `CHECK` returns `ERR-31392`, and a foreign-key violation returns
  `ERR-31077`.
- Insert fires the target's statement-level and row-level triggers.

Example returning values:

```sql
VAR v_eno OUTPUT INTEGER;
VAR v_name OUTPUT VARCHAR(40);

PREPARE INSERT INTO employees(eno, name) VALUES (30, 'Sidor')
RETURNING eno, name INTO :v_eno, :v_name;
PRINT VAR;
```

## 3. UPDATE

### 3.1. Syntax

```sql
UPDATE [/*+ hints */] table_reference [, table_reference ...]
SET assignment [, ...]
[WHERE condition]
[RETURNING expression [, ...] [BULK COLLECT] INTO variable [, ...]]
[LIMIT count | offset, count | count OFFSET offset];
```

There is no `FROM` keyword after `UPDATE`. Multiple tables are separated by commas
or joined with `[INNER | LEFT [OUTER] | RIGHT [OUTER] | FULL [OUTER]] JOIN ... ON
...`. `FULL OUTER JOIN` is prohibited for multi-table DML.

### 3.2. SET assignments

Four forms are supported:

```sql
column = expression
column = DEFAULT
(column [, ...]) = (expression [, ...])
(column [, ...]) = (subquery)
```

The single-column form `(column) = expression` is also allowed. In a multi-table
`UPDATE`, a column can be qualified by a table alias; qualification is required
when the name is ambiguous.

- The same column of one table cannot be assigned twice (`ERR-31072`).
- The right side can contain constants, columns from the current and joined
  tables, functions, sequences, and scalar subqueries.
- Aggregate and analytic functions directly in an assignment are prohibited
  (`ERR-31061`, `ERR-3146D`). Aggregates inside a scalar subquery are allowed.
- A scalar subquery must return no more than one row. If it returns no rows, the
  column is assigned `NULL`.
- In tuple form, the number of columns and values must match; `DEFAULT` is not
  allowed inside a tuple list and must be specified as a separate assignment.
- `DEFAULT` restores the column's default value; for `TIMESTAMP`, it uses the
  current system time.

```sql
UPDATE employees SET salary = salary * 1.1 WHERE dept_id = 10;

UPDATE bonuses
SET (bonus, commission) = (SELECT AVG(bonus), AVG(commission) FROM bonuses)
WHERE eno = 12;

UPDATE employees SET status = DEFAULT, modified = DEFAULT WHERE id = 30;
```

### 3.3. Joins and multi-table UPDATE

`UPDATE` can modify multiple tables in one statement:

```sql
UPDATE employees e, departments d
SET e.dept_name = d.name, d.employee_count = d.employee_count + 1
WHERE e.dept_id = d.id AND e.id = 30;

UPDATE employees e
LEFT JOIN departments d ON e.dept_id = d.id
SET e.dept_name = d.name
WHERE e.id = 30;
```

For the multi-table form:

- `RETURNING` and `LIMIT` are prohibited;
- `FULL OUTER JOIN` is prohibited;
- a table can appear multiple times with different aliases; repeating an alias is
  prohibited;
- each modified view must satisfy the key-preserved and single-base-table rules;
- compressed columns cannot be modified;
- the returned row count is the sum of updated rows across target tables.

### 3.4. SET ROW in PSM

PSM supports assigning an entire row:

```sql
UPDATE employees SET ROW = employee_rec WHERE eno = 10;
```

This form occupies the entire `SET` list and cannot be combined with other
assignments.

The right side is a record/row-type variable, an associative-array record element,
a function call returning a record, or a host-variable list allowed inside PSM. The field count must match the table's
column count. `SET ROW` is not allowed outside PSM. This form is not used in
`MERGE`.

### 3.5. Restrictions and examples

- Without `WHERE`, all target rows are updated.
- `LIMIT` selects rows in plan order; the user cannot specify an order.
- Changing a partition key requires `ENABLE ROW MOVEMENT`.
- A replicated table's primary key and a shard key cannot be updated.
- DML through a read-only view or in `READ ONLY` mode is prohibited.
- Constraint violations cancel the entire statement.
- `UPDATE` fires the corresponding triggers and checks foreign keys.

```sql
UPDATE employees SET salary = 2500 WHERE eno = 15;
UPDATE employees SET salary = salary * 1.07;
UPDATE employees SET salary = 0 LIMIT 100;
UPDATE employees SET salary = salary + 1 LIMIT 100 OFFSET 20;
```

## 4. DELETE

### 4.1. Four forms

```sql
DELETE [/*+ hints */] table_reference [AS alias]
[WHERE condition]
[RETURNING expression [, ...] [BULK COLLECT] INTO variable [, ...]]
[LIMIT ...];

DELETE [/*+ hints */] FROM table_reference [AS alias]
[WHERE condition]
[RETURNING ...]
[LIMIT ...];
```

The first two forms are equivalent and delete rows from one table, view, or inline
view.

Multi-table deletion:

```sql
DELETE [/*+ hints */] target [, target ...]
FROM table_reference [, table_reference ...]
[WHERE condition];

DELETE [/*+ hints */] FROM target [, target ...]
USING table_reference [, table_reference ...]
[WHERE condition];
```

`target` is the table name without schema qualification or its alias. If a table
in `FROM`/`USING` has an alias, the target list uses that alias. Joins are expressed
with commas or `JOIN ... ON ...`, as in `UPDATE`.

### 4.2. Restrictions and examples

- Without `WHERE`, all rows are deleted.
- `RETURNING` returns values from deleted rows.
- `LIMIT` works only for the single-table form; selection order is not guaranteed.
- `RETURNING` and `LIMIT` are prohibited for multi-table deletion.
- `FULL OUTER JOIN` is prohibited.
- The target can be an updatable view or inline view if the key-preserved or
  `INSTEAD OF` rules are satisfied.
- A queue allows direct `DELETE` only when `DELETE ON` is set.
- Deleting a parent row checks foreign keys; `CASCADE` and `SET NULL` are applied
  according to the constraint definition.
- The deleted-row counter for the multi-table form is unreliable in the current
  build; see [Open issues](#11-open-issues).

```sql
DELETE FROM orders;
DELETE employee FROM employees employee, departments department
WHERE employee.dept_id = department.id AND department.name = 'CLOSED';

DELETE FROM e USING employees e, departments d
WHERE e.dept_id = d.id AND d.name = 'CLOSED';

DELETE FROM employees WHERE eno = 2 LIMIT 1;
```

## 5. MOVE

`MOVE` transfers selected rows from one table to another: the rows are inserted
into the target and deleted from the source in one statement.

```sql
MOVE [/*+ hints */]
INTO [schema.]target [PARTITION (partition)] [(column [, ...])]
FROM [schema.]source [PARTITION (partition)] [(expression | DEFAULT [, ...])]
[WHERE condition]
[LIMIT count | offset, count | count OFFSET offset];
```

Rules:

- `INSERT` on the target and `DELETE` on the source are required;
- source and target must be different tables (`ERR-31205`);
- views, queues, and materialized views are not allowed;
- the value list can contain source columns, constants, expressions, and
  `DEFAULT`; aggregate and analytic functions are prohibited;
- if the value list is omitted, all visible source columns are used in physical
  order;
- if the target column list is omitted, all target columns are used;
- omitted target columns receive `DEFAULT` or `NULL`;
- the number of target columns and expressions must match;
- `WHERE` and `LIMIT` apply to the source;
- hints after `MOVE` apply to the source retrieval plan;
- `RETURNING` is not supported;
- triggers and constraints apply to both target and source;
- if insertion fails, the source row is not deleted;
- the returned row count equals the number of moved rows.

```sql
MOVE INTO archive(eno, name)
FROM employees(eno, name)
WHERE retired = 1;

MOVE INTO history PARTITION(P2026) (id, value)
FROM staging PARTITION(PNEW) (id, value + 1)
WHERE processed = 0
LIMIT 1000;
```

## 6. MERGE

`MERGE` compares source rows with the target using `ON` and performs the available
update and insert actions.

```sql
MERGE [/*+ hints */]
INTO [schema.]target [PARTITION (partition)] [AS target_alias]
USING table_reference | joined_table | (select_statement) [AS source_alias]
ON condition
merge_action [, ...];
```

Actions:

```sql
WHEN MATCHED THEN
UPDATE SET assignment [, ...]
[WHERE condition]
[LIMIT ...]
[DELETE [WHERE condition] [LIMIT ...]]

WHEN NOT MATCHED THEN
INSERT [(column [, ...])] VALUES (expression | DEFAULT [, ...])
[WHERE condition]

WHEN NO ROWS THEN
INSERT [(column [, ...])] VALUES (expression | DEFAULT [, ...])
```

Rules:

- the target is a table, not a view; one target partition is allowed;
- the source is a table, view, inline view, or join; `FROM` forms match `SELECT`,
  including table functions, remote tables, `PIVOT`/`UNPIVOT`, and `LATERAL`;
- a hint after `MERGE` applies to the generated source and DML action plans;
- `WHEN MATCHED`, `WHEN NOT MATCHED`, and `WHEN NO ROWS` can each appear at most
  once and in any order;
- at least one `UPDATE` or `INSERT` is required; `WHEN MATCHED THEN DELETE`
  without `UPDATE` is not allowed;
- `WHEN NO ROWS` runs once if the source result is empty. It does not mean "no
  unmatched rows" and does not allow `WHERE`;
- `WHEN NOT MATCHED` evaluates its `WHERE` before inserting;
- nested `DELETE` runs only after a successful `UPDATE` and only for the updated
  row;
- a target column used in `ON` cannot be updated (`ERR-31387`);
- `UPDATE` accepts ordinary `SET` assignments, except `SET ROW`;
- ambiguity in `ON` is not prohibited: multiple source rows can update or insert
  the same target row multiple times;
- `RETURNING` is not supported;
- the returned row count is the sum of updates and inserts; a subsequent delete
  does not increase it.

Example:

```sql
MERGE INTO employees d
USING new_employees s
ON d.eno = s.eno
WHEN MATCHED THEN
    UPDATE SET d.name = s.name, d.salary = s.salary
    WHERE s.active = 1
WHEN NOT MATCHED THEN
    INSERT (d.eno, d.name, d.salary)
    VALUES (s.eno, s.name, s.salary)
    WHERE s.active = 1;
```

## 7. ENQUEUE

`ENQUEUE` adds one message to a queue.

```sql
ENQUEUE [/*+ hints */]
INTO [schema.]queue [(column [, ...])]
VALUES (expression | DEFAULT [, ...]);
```

A size-based queue has the following columns:

| Column | Type | Purpose |
|---|---|---|
| `MSGID` | `BIGINT` | Primary key generated by a service sequence |
| `MESSAGE` | `VARCHAR(size)` | Message text |
| `CORRID` | `INTEGER` | User-defined correlation identifier |
| `ENQUEUE_TIME` | `DATE` | Enqueue time; defaults to `SYSDATE` |

A structured queue contains `MSGID`, `ENQUEUE_TIME`, and user-defined columns.
When creating a queue, a user column cannot be named `MSGID` or `ENQUEUE_TIME`.

Restrictions:

- one statement adds exactly one message;
- multi-row `VALUES`, `DEFAULT VALUES`, `SELECT`, `RETURNING`, `PARTITION`, and
  `WAIT` are not supported;
- the column list is optional, but the value count must match the number of listed
  or all visible columns;
- `MSGID` should be omitted from the column list: the identifier is generated
  only when the column is absent from the insert list. An explicit `DEFAULT`
  inserts `NULL` and fails with `ERR-31074`. `DEFAULT` for `ENQUEUE_TIME` uses
  the current date;
- a queue cannot be the target of an ordinary `INSERT`.

```sql
ENQUEUE INTO q_events(message, corrid) VALUES ('order created', 100);
ENQUEUE INTO q_events(message, corrid, enqueue_time)
VALUES ('order paid', 100, DEFAULT);
```

## 8. DEQUEUE and message retrieval

`DEQUEUE` retrieves one matching message and deletes it from the queue.

```sql
DEQUEUE [/*+ hints */] target_list
[INTO variable [, ...] | BULK COLLECT INTO variable [, ...]]
FROM [schema.]queue
[WHERE condition]
[FIFO | LIFO]
[NOWAIT | WAIT n [unit]];
```

`target_list` uses `SELECT` list syntax: columns, expressions, aliases, and `*`.
`INTO` specifies host variables or PSM variables; `BULK COLLECT` collects the result
into an associative array.

Behavior:

- `FIFO` is the default: the oldest matching message is selected;
- `LIFO` selects the newest message;
- `WHERE` filters messages; subqueries in it are prohibited (`ERR-31226`);
- only one queue is allowed in `FROM`; views and ordinary tables are prohibited
  (`ERR-31222`);
- if the queue is empty and neither `NOWAIT` nor `WAIT` is specified, the statement
  waits for a message; `NOWAIT` or `WAIT` expiry returns an empty result;
- deletion occurs regardless of `DELETE ON/OFF`; that setting restricts only direct
  `DELETE`;
- `DEQUEUE` checks the `SELECT` privilege on the queue.

```sql
DEQUEUE message, corrid FROM q_events WHERE corrid = 100 FIFO NOWAIT;
DEQUEUE message FROM q_events LIFO WAIT 5 SEC;
DEQUEUE corrid + 1 AS next_id, message FROM q_events WAIT 100 MSEC;
```

An ordinary `SELECT` from a queue does not delete messages. Selective locking and
transfer use:

```sql
SELECT message FROM q_events WHERE corrid = 100 FOR UPDATE NOWAIT;

SELECT message FROM q_events FOR MOVE AND DELETE;

INSERT INTO processed_events(id, message)
SELECT corrid, message FROM q_events FOR MOVE AND DELETE;
```

`FOR UPDATE` locks selected messages but does not retrieve them. `FOR MOVE AND
DELETE` retrieves and deletes all rows satisfying `WHERE`; combined with
`INSERT ... SELECT` (including `INSERT ALL`), it transfers them to the target table.

**Warning:** in the current build, `FOR MOVE AND DELETE` does not verify that the
source is a queue. On an ordinary table, this form deletes the selected rows. Use
it only for queues; the defect is described in [Open issues](#11-open-issues).

Direct `DELETE` from a queue deletes all matching messages and is allowed only
when `DELETE ON` is set:

```sql
ALTER QUEUE q_events DELETE OFF;
DELETE FROM q_events;             -- ERR-31220

ALTER QUEUE q_events DELETE ON;
DELETE FROM q_events WHERE corrid = 100;
```

## 9. Internal shard forms

The shard executor grammar allows one of the following prefixes before `INSERT`,
`UPDATE`, and `DELETE`:

```sql
SHARD
NODE[META]
NODE[DATA]
NODE[DATA()]
NODE[DATA('node1' [, 'node2' ...])]
```

In addition, `INSERT ... SELECT` can contain the same prefix between the target
table and `SELECT`, and `LIMIT` can use the `FOR SHARD count` form. These are
internal forms for routing sharded statements; they are not required for ordinary
use.

## 10. Errors

Main DML errors:

| Code | Cause |
|---|---|
| `ERR-31001` | Syntax error or a prohibited clause form. |
| `ERR-31003` | Syntax was parsed, but the form is not supported. |
| `ERR-31007` | A column is repeated in an insert list. |
| `ERR-31009` | Invalid `LIMIT` value. |
| `ERR-31031` | Object not found or does not allow the requested operation. |
| `ERR-31053` / `ERR-31054` | Too few / too many insert values. |
| `ERR-31055` | Primary-key update on a replicated table. |
| `ERR-31056` / `ERR-31074` | `NOT NULL` violation. |
| `ERR-31057` | DML on a closed or inaccessible table. |
| `ERR-31058` | Column not found. |
| `ERR-31061` | Aggregate function in a prohibited location. |
| `ERR-31064` / `ERR-31065` / `ERR-31066` / `ERR-31235` | `GROUP BY`/`HAVING`, aggregate, `DISTINCT`/set operators (`UNION`, `UNION ALL`, `INTERSECT`, `MINUS`), or join with `FOR UPDATE`. |
| `ERR-31072` | A target column is repeated in `SET`. |
| `ERR-11058` | Unique violation. |
| `ERR-31076` / `ERR-31077` | Foreign-key violation: child rows exist / parent row not found. |
| `ERR-31185` | Subquery in a prohibited location. |
| `ERR-311B1` | Insufficient DML privileges. |
| `ERR-311BF` | DML on a `SYSTEM_` meta-table by a user other than `SYSTEM_`. |
| `ERR-31205` | `MOVE` between the same table. |
| `ERR-31220` | DML on a queue is prohibited. |
| `ERR-31221` | `ENQUEUE` on an ordinary table. |
| `ERR-31222` | `DEQUEUE` on an ordinary table or view. |
| `ERR-31226` | Subquery in `DEQUEUE`'s `WHERE`. |
| `ERR-3128A` | Key value does not match the partition, or row movement is disabled. |
| `ERR-3134C` | LOB column in `RETURNING` outside a supported context. |
| `ERR-3134E` | `RETURNING` expression count does not match the `INTO` variable count. |
| `ERR-3134F` | Sequence in a prohibited location. |
| `ERR-31375` | DML on a materialized view in a prohibited form. |
| `ERR-31387` | Update of a column used in `MERGE`'s `ON`. |
| `ERR-31392` | `CHECK` violation. |
| `ERR-3139D` | Explicit use of a hidden column. |
| `ERR-313A4` / `ERR-313A5` | Key-preserved rule violated / view columns map to different base tables. |
| `ERR-313AE` | DML on a `WITH READ ONLY` view. |
| `ERR-313D6` | Write access to a table or partition is denied. |
| `ERR-3140D` | Invalid use of `DEFAULT`. |
| `ERR-3146D` | Analytic function in a prohibited location. |

Full descriptions are available in the [error code reference](../error-codes.md).

## 11. Open issues

1. **`FOR MOVE AND DELETE` on an ordinary table.** The form is intended for queues,
   but the current check does not restrict it to queues. On an ordinary table, it
   returns the selected rows and deletes them; in `INSERT ... SELECT` (including
   `INSERT ALL`), this deletes source rows. The server should either reject the form
   for non-queues or explicitly define it as a separate deleting `SELECT`. Until
   then, use it only for queues.
2. **Multi-table `DELETE` counter.** When two matching rows are deleted from two
   tables, four rows are actually deleted, but the client reports six. The
   `rows deleted` counter for the multi-table form must not be used as the number
   of actually deleted rows without a separate check.
3. **`UPDATE ... RETURNING` through a view.** On an ordinary table, `RETURNING`
   returns new values. When updating a simple view in the tested build, old values
   were returned, although a subsequent `DELETE ... RETURNING` already saw the
   updated row. Executor behavior needs clarification before identical semantics
   can be promised for tables and views.

[Back to section](README.md) · [Home](../../README.md)
