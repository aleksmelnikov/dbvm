[Back to section](README.md) · [Home](../../README.md)

# SELECT

`SELECT` reads rows from tables, views, queues, and other sources, evaluates
expressions, and returns a relational result. A statement may contain several
query blocks joined by set operators, common table expressions (`WITH`),
grouping, hierarchical processing, window functions, `PIVOT`/`UNPIVOT`, sorting,
and row limiting.

In this section, square brackets denote an optional syntax part and braces denote
a choice between alternatives.

## Contents

- [1. General rules](#1-general-rules)
    - [1.1. Processing order](#11-processing-order)
    - [1.2. DUAL and queries without FROM](#12-dual-and-queries-without-from)
    - [1.3. Names, aliases, and result columns](#13-names-aliases-and-result-columns)
    - [1.4. Privileges](#14-privileges)
    - [1.5. Transactions, locks, and side effects](#15-transactions-locks-and-side-effects)
    - [1.6. Optimizer hints](#16-optimizer-hints)
- [2. Full syntax](#2-full-syntax)
- [3. SELECT list and expressions](#3-select-list-and-expressions)
    - [3.1. Target items](#31-target-items)
    - [3.2. ALL and DISTINCT](#32-all-and-distinct)
    - [3.3. Arithmetic and string expressions](#33-arithmetic-and-string-expressions)
    - [3.4. CASE and CAST](#34-case-and-cast)
    - [3.5. Predicates](#35-predicates)
    - [3.6. Functions and sequences](#36-functions-and-sequences)
- [4. Set operators](#4-set-operators)
- [5. WITH](#5-with)
    - [5.1. Non-recursive CTEs](#51-non-recursive-ctes)
    - [5.2. Recursive CTEs](#52-recursive-ctes)
- [6. FROM and joins](#6-from-and-joins)
    - [6.1. Table references](#61-table-references)
    - [6.2. ANSI joins](#62-ansi-joins)
    - [6.3. Comma joins and Oracle outer join](#63-comma-joins-and-oracle-outer-join)
    - [6.4. LATERAL, CROSS APPLY, and OUTER APPLY](#64-lateral-cross-apply-and-outer-apply)
    - [6.5. Inline views](#65-inline-views)
    - [6.6. Table functions](#66-table-functions)
    - [6.7. Remote tables](#67-remote-tables)
- [7. WHERE and subqueries](#7-where-and-subqueries)
- [8. GROUP BY and HAVING](#8-group-by-and-having)
    - [8.1. Ordinary grouping](#81-ordinary-grouping)
    - [8.2. Aggregate functions](#82-aggregate-functions)
    - [8.3. ROLLUP, CUBE, and GROUPING SETS](#83-rollup-cube-and-grouping-sets)
- [9. Window functions](#9-window-functions)
    - [9.1. OVER syntax](#91-over-syntax)
    - [9.2. Window frames](#92-window-frames)
    - [9.3. Functions](#93-functions)
    - [9.4. WITHIN GROUP and KEEP](#94-within-group-and-keep)
- [10. Hierarchical queries](#10-hierarchical-queries)
- [11. PIVOT and UNPIVOT](#11-pivot-and-unpivot)
- [12. ORDER BY](#12-order-by)
- [13. TOP, LIMIT, and LOOP](#13-top-limit-and-loop)
- [14. FOR UPDATE, FOR MOVE AND DELETE, and WITH READ ONLY](#14-for-update-for-move-and-delete-and-with-read-only)
- [15. SELECT in PSM: INTO and BULK COLLECT INTO](#15-select-in-psm-into-and-bulk-collect-into)
- [16. Pseudocolumns](#16-pseudocolumns)
- [17. Internal and service forms](#17-internal-and-service-forms)
- [18. Errors](#18-errors)
- [19. Open issues and defects](#19-open-issues-and-defects)

## 1. General rules

### 1.1. Processing order

The logical processing order of an ordinary query block is:

1. `FROM` and joins.
2. `START WITH`/`CONNECT BY` for a hierarchical query.
3. `WHERE`.
4. `GROUP BY` and aggregation.
5. `HAVING`.
6. Evaluation of the `SELECT` list, `DISTINCT`, and window functions.
7. `ORDER BY`.
8. `TOP`/`LIMIT` or `LOOP`.

Set operators combine already processed query blocks. `ORDER BY`, `LIMIT`, and
`LOOP` appear after the entire set expression when they apply to the whole
result. `TOP` appears inside an individual `SELECT` block.

Without `ORDER BY`, row order is undefined. The presence of an index, physical
row order, or a particular execution plan does not guarantee a sequence.

### 1.2. DUAL and queries without FROM

If `FROM` is omitted, the server uses the equivalent of `X$DUAL`. Therefore the
following queries each return one row:

```sql
SELECT 1 AS one;
SELECT 1 AS one FROM DUAL;
SELECT 1 AS one FROM DUAL WHERE 1 = 1;
```

`DUAL` contains one column, `DUMMY`, with the value `X`:

```sql
SELECT * FROM DUAL;       -- DUMMY = 'X'
SELECT COUNT(*) FROM DUAL;
```

`WHERE` can filter the single `DUAL` row. The condition must be a predicate:
`WHERE 1` is rejected, while `WHERE 1 = 1` is valid.

### 1.3. Names, aliases, and result columns

- Unquoted names are converted to uppercase. A name in double quotes preserves
  its case and permits characters that would otherwise be invalid.
- Table, column, and alias names are limited to 128 bytes.
- A schema is written as `schema.table`; without a schema, the object is searched
  for in the current user's schema. Synonyms are resolved during object lookup.
- A table alias follows the table name, partition clause, and `PIVOT`/`UNPIVOT`:
  `[AS] alias`. After an alias is introduced, the original table name is not used
  in the query. Source aliases must be unique: reusing an alias makes column
  references ambiguous (`ERR-31059`), although a query that does not reference
  those sources' columns can execute in the checked build.
- A column alias follows the expression: `[AS] alias`. A string alias is also
  accepted, for example `SELECT 1 AS "one value"`.
- A column alias is visible in `ORDER BY`, but not in `WHERE`, `ON`, `GROUP BY`,
  or `HAVING` of the same query block.
- For an expression without an alias, the server derives the displayed column
  name from the expression text or function name. Client code should use
  explicit aliases for portability.
- An ordinary `SELECT` permits duplicate result names. CTEs, inline views, views,
  and client access by name are easier to use with unique aliases.
- `*` expands in `FROM` source order and, within a source, in column order.
  `*`, `table.*`, and `schema.table.*` are supported.

No more than 32 table references and views may participate in one query block,
including references in conditions. Multiple aliases of the same table count
separately. A 33rd reference produces `ERR-31209`. In addition, no more than 65535
internal tuples are available to process one query; exceeding this produces
`ERR-3111D`.

### 1.4. Privileges

The server checks owner privileges, direct user grants, grants through roles,
`PUBLIC`, the system privileges `SELECT ANY TABLE`/`SELECT ANY SEQUENCE`, and the
users `SYS`/`SYSTEM_`.

| Operation | Requirement |
|---|---|
| Read a table, partition, or synonym | `SELECT` on the base object |
| Read a view | `SELECT` on the view; the query runs with the view owner's rights |
| Use `sequence.CURRVAL`/`NEXTVAL` | `SELECT` on the sequence |
| Call a stored function or package | `EXECUTE` on the object |
| Fixed table or performance view (`X$`, `V$`) | No separate object grant check; name and object-type restrictions apply |
| Schema `SYSTEM_` meta-tables | No separate SELECT check on meta-tables |
| Remote table | No local `SELECT` check; the remote side checks rights when executing the remote query |

Reading a view does not require the caller to hold an additional `SELECT` grant
on its base tables. In the checked build, a grant of `SELECT` on the view alone
allowed reads even after the direct grant on the base table was revoked.

See [DCL](dcl.md) for grants and roles.

### 1.5. Transactions, locks, and side effects

An ordinary `SELECT` does not modify rows. Reads run in the current transaction
and follow its isolation mode. `SELECT ... FOR UPDATE` acquires row locks until
`COMMIT`/`ROLLBACK`. `FOR MOVE AND DELETE` is intended for queues; its behavior on
an ordinary table is described in
[FOR UPDATE and related forms](#14-for-update-for-move-and-delete-and-with-read-only).

Exceptions to the read-only principle are:

- `sequence.NEXTVAL` changes sequence state; a transaction rollback does not
  return the issued value;
- a user-defined function can perform DML or change package state;
- `FOR MOVE AND DELETE` can delete rows from an ordinary table in the current
  build;
- internal shard forms route a query but are not ordinary user DML.

### 1.6. Optimizer hints

Hints appear immediately after `SELECT`, before `ALL`/`DISTINCT` and `TOP`:

```sql
SELECT /*+ INDEX(t, i1) */ id FROM t;
SELECT /*+ FULL(t) */ id FROM t;
SELECT /*+ USE_NL(a, b) */ a.id FROM a, b WHERE a.id = b.id;
```

The `+` sign must immediately follow `/*`. Multiple hints are separated by
spaces. Hints affect the plan, not the meaning of the result; hints that are not
parsed are ignored.

The complete catalog of forms and parameters — table and index access, joins,
views, parallelism, caching, grouping, set operations, Subquery Unnesting,
`FIRST_ROWS`, bucket sizes, and spatial parameters — appears in
[DML — optimizer hints](dml.md#15-optimizer-hints). It also applies to `SELECT`;
DML-specific hints such as `APPEND`, `DISABLE_INSERT_TRIGGER`, and
`WITHOUT_RETRY` do not apply to an ordinary `SELECT`.

## 2. Full syntax

```sql
[WITH cte_name [(column [, ...])] AS (select_statement)
      [, cte_name [(column [, ...])] AS (select_statement)] ...]

query_expression
[ORDER BY sort_specification [, ...]]
[LIMIT limit_values | LOOP expression]
[FOR UPDATE [NOWAIT | WAIT number [SEC | MSEC | USEC]]
 | FOR MOVE AND DELETE]
[WITH READ ONLY]
```

`query_expression`:

```sql
query_term
[{ UNION [ALL] | INTERSECT | MINUS } query_term ...]
| (query_expression)
```

A `query_term` is one block:

```sql
SELECT /*+ hints */ { ALL | DISTINCT }
       [TOP number | TOP (number) | TOP 100 PERCENT]
       target_list
       [INTO variable [, ...] | BULK COLLECT INTO variable [, ...]]
       [FROM table_reference [, ...]]
       [WHERE expression]
       [START WITH expression CONNECT BY expression [IGNORE LOOP]
        | CONNECT BY [NOCYCLE] expression [IGNORE LOOP] [START WITH expression]]
       [GROUP BY group_expression [, ...]]
       [HAVING expression]
```

`sort_specification`:

```sql
expression [ASC | DESC] [NULLS FIRST | NULLS LAST]
```

`limit_values`:

```sql
count
| start, count
| count OFFSET start
```

`WITH` does not contain the keyword `RECURSIVE`. Recursion is determined by a
self-reference inside a CTE. Full restrictions appear in [WITH](#5-with).

## 3. SELECT list and expressions

### 3.1. Target items

```sql
target_list:
    *
  | table.*
  | schema.table.*
  | arithmetic_expression [[AS] alias]
  | arithmetic_expression 'alias'
```

Examples:

```sql
SELECT id, val, n + 1 AS next_n FROM T;
SELECT T.*, S_SEQ.NEXTVAL AS seq_value FROM T;
SELECT CASE WHEN n >= 30 THEN 'high' ELSE 'low' END AS category FROM T;
SELECT (SELECT MAX(n) FROM T) AS max_n FROM DUAL;
```

Target-expression restrictions:

- a value list, logical condition, or comparison cannot be a standalone item in
  the `SELECT` list;
- `BOOLEAN`, `ROW`, `RECORD`, `ASSOCIATIVE ARRAY`, and `REF CURSOR` cannot be
  returned as one column of an ordinary `SELECT`;
- a scalar subquery must return no more than one column and one row;
- a host variable or PSM variable in the `SELECT` list is allowed only in a
  supported PSM context;
- the Oracle outer-join operator `(+)` is not allowed in a target expression;
- `_PROWID` can be used in a simple query, but not with `DISTINCT`, `GROUP BY`,
  `ORDER BY`, or set operators.

### 3.2. ALL and DISTINCT

```sql
SELECT [ALL | DISTINCT] target_list ...
```

`ALL` preserves all rows and is the default. `DISTINCT` removes duplicate
combinations of target-column values; `NULL` is treated as a repeated value just
like other values.

For `DISTINCT`, all target expressions must support equality comparison. LOB,
binary/geometry, `_PROWID`, lists, and non-comparable collection types are not
allowed. An `ORDER BY` expression with `DISTINCT` must correspond to an
expression in the `SELECT` list.

```sql
SELECT DISTINCT grp FROM T ORDER BY grp;
SELECT DISTINCT grp, val FROM T ORDER BY grp, val;
```

### 3.3. Arithmetic and string expressions

The following are supported:

```sql
+expression
-expression
expression + expression
expression - expression
expression * expression
expression / expression
expression || expression
(expression)
```

`||` performs concatenation using DBVM type-conversion rules. The `%` operator
is not a remainder operator; it is used for PSM cursor attributes. Use `MOD` for
a remainder.

Literal types and rules are described in [Data types](data-types.md). The date
pseudovalues `SYSDATE`, `SYSTIMESTAMP`, `SYSDATETIME`, `CURRENT_DATE`,
`CURRENT_TIMESTAMP`, `UNIX_DATE`, and `UNIX_TIMESTAMP` are written without
parentheses and have one value within a statement.

### 3.4. CASE and CAST

Simple and searched `CASE` expressions are supported:

```sql
CASE expression
    WHEN value THEN expression
    [WHEN value THEN expression ...]
    [ELSE expression]
END

CASE
    WHEN condition THEN expression
    [WHEN condition THEN expression ...]
    [ELSE expression]
END
```

If no branch matches and `ELSE` is absent, the result is `NULL`. Branch types are
converted to a common type according to DBVM rules.

```sql
SELECT CASE grp WHEN 1 THEN 'one' ELSE 'other' END AS label FROM T;
SELECT CASE WHEN n BETWEEN 20 AND 30 THEN 'middle' ELSE 'edge' END AS band
FROM T;
```

Explicit type conversion:

```sql
CAST(expression AS data_type)
```

Examples include `CAST(n AS VARCHAR(20))`, `CAST('42' AS INTEGER)`, and
`CAST(dt AS DATE)`. Restrictions and the conversion table appear in
[Data types](data-types.md).

### 3.5. Predicates

`WHERE`, `ON`, `HAVING`, `START WITH`, and `CONNECT BY` conditions require a
predicate expression. An arithmetic expression or number without a comparison
is not suitable: `WHERE 1` returns `ERR-311D5`.

Operator precedence, from highest to lowest, is `*` and `/`, then `+` and `-`,
then `||`, comparisons, `NOT`, `AND`, and `OR`. Parentheses override this order.

```sql
condition:
    [NOT] condition
  | condition AND condition
  | condition OR condition
  | expression [NOT] BETWEEN low AND high
  | expression [NOT] LIKE pattern [ESCAPE escape_char]
  | expression { = | <> | != | < | <= | > | >= } expression
  | expression { = | <> | != | < | <= | > | >= }
      { ALL | ANY | SOME } (expression_list | subquery)
  | expression { IN | NOT IN } (expression_list | subquery)
  | expression IS [NOT] NULL
  | [NOT] EXISTS (subquery)
  | UNIQUE (subquery)
```

`!=` is a synonym for `<>`. `SOME` is a synonym for `ANY`. `IN` is equivalent to
`= ANY`, and `NOT IN` to `<> ALL`. Normal three-valued NULL rules apply:

- comparison with `NULL` yields `UNKNOWN`;
- `NOT IN` with a subquery that returns `NULL` does not select the row;
- `EXISTS` checks whether a row exists, not the value of its columns.

In DBVM, `UNIQUE(subquery)` is true only when the subquery returns exactly one
row. It is not a test for the absence of duplicates in a set.

`REGEXP_LIKE` and other regular-expression functions return a logical result and
are used as functions, for example:

```sql
SELECT id FROM T WHERE REGEXP_LIKE(val, '^[a-z]+$');
```

### 3.6. Functions and sequences

Expressions can use built-in functions, stored functions, package functions, and
table functions in `TABLE(...)`. Named argument notation with `=>` is not
supported in a SQL call.

Input host variables (`:name` or `?`) are allowed in predicates and other places
where the client supplies a defined type. In direct SQL outside PSM, a variable
with no defined type is not allowed in the `SELECT` list, `GROUP BY`, or
`ORDER BY`; PSM uses typed procedure variables.

A sequence is referenced as `[schema.]sequence.CURRVAL` or
`[schema.]sequence.NEXTVAL`:

```sql
SELECT S_SEQ.NEXTVAL AS n FROM DUAL;
SELECT S_SEQ.CURRVAL AS n FROM DUAL;
```

In a build with sharding enabled, `CURRVAL` is rejected with `ERR-E1065`.

Sequence restrictions:

| Location | Restriction |
|---|---|
| `SELECT` list of a simple query | Allowed |
| `WHERE`, `ON` | Prohibited |
| `GROUP BY`, `HAVING`, query with aggregation | Prohibited |
| `SELECT DISTINCT` | Prohibited |
| `ORDER BY` | Prohibited |
| Set operators | Prohibited |
| View definition | Prohibited |
| `LIMIT`, `LOOP` | Prohibited |

## 4. Set operators

```sql
select_branch
[{ UNION [ALL] | INTERSECT | MINUS } select_branch ...]
```

| Operator | Duplicates |
|---|---|
| `UNION` | Removed |
| `UNION ALL` | Preserved |
| `INTERSECT` | Removed |
| `MINUS` | Rows from the left side that are absent on the right; duplicates removed |

There are no `INTERSECT ALL`, `MINUS ALL`, or `EXCEPT` forms. `EXCEPT` is not a
synonym for `MINUS`.

Rules:

- all operators have the same precedence and are evaluated from left to right;
- parentheses around a `query_expression` change grouping;
- the number of target expressions in every branch must match;
- result-column names come from the first branch;
- for `UNION`, `INTERSECT`, and `MINUS`, corresponding types must be comparable;
  `UNION ALL` converts to a common type, but lists and `_PROWID` remain
  prohibited;
- `ORDER BY` applies to the whole result and permits only a name or position of
  a first-branch column, not an arbitrary expression;
- `LIMIT`/`LOOP` also apply to the whole result;
- `FOR UPDATE` with set operators is prohibited.

Left-associativity example:

```sql
-- Result: 1 and 2. First (1 MINUS 2), then UNION 2.
SELECT 1 AS x FROM DUAL
MINUS SELECT 2 FROM DUAL
UNION SELECT 2 FROM DUAL;

-- Result: 1. First (1 UNION ALL 2), then MINUS 2.
SELECT 1 AS x FROM DUAL
UNION ALL SELECT 2 FROM DUAL
MINUS SELECT 2 FROM DUAL;
```

The set-tree depth is limited by `__MAX_SET_OP_RECURSION_DEPTH`: the default is
1024 and the allowed range is 128…16384. Exceeding it produces a maximum-depth
error.

## 5. WITH

`WITH` defines common table expressions (CTEs) visible in the main query and in
another CTE of the same statement.

```sql
WITH q1 [(column [, ...])] AS (select_statement)
   , q2 [(column [, ...])] AS (select_statement)
SELECT ...
```

### 5.1. Non-recursive CTEs

Rules:

- the keyword `RECURSIVE` is not used;
- the column-alias list is optional; if present, its length must match the number
  of target expressions in the CTE; a CTE cannot contain more than 1024 columns;
- CTEs are processed in writing order: a later CTE can reference earlier ones,
  but not later ones;
- a CTE name takes precedence over a base table with the same name in its scope;
- an ordinary CTE can be referenced multiple times;
- a CTE body is a `select_statement`: it can contain `ORDER BY`, `LIMIT`, or
  `LOOP`, but not another leading `WITH` and not `FOR UPDATE`;
- `WITH` is allowed before the main query, inside an inline view, and inside a
  scalar subquery;
- CTE materialization is not guaranteed; the optimizer can merge the query or
  materialize it according to the plan.

```sql
WITH q1 AS (SELECT id, val FROM T WHERE grp = 1),
     q2 AS (SELECT * FROM q1)
SELECT * FROM q2 ORDER BY id;
```

### 5.2. Recursive CTEs

A CTE becomes recursive when it references its own name. It requires column
aliases and a top-level `UNION ALL` with exactly two branches:

```sql
WITH REC(n) AS (
    SELECT 1 FROM DUAL
    UNION ALL
    SELECT n + 1 FROM REC WHERE n < 4
)
SELECT n FROM REC ORDER BY n;
```

Restrictions:

| Condition | Requirement |
|---|---|
| Operator | `UNION ALL` only |
| Number of branches | Exactly two |
| Column list | Required |
| Anchor branch | Does not reference the CTE |
| Recursive branch | References the CTE directly in `FROM` |
| Self-references in the recursive branch | One |
| Indirect recursion through a subquery/view | Prohibited |
| `DISTINCT`, `GROUP BY`, `GROUPING SETS`, `CONNECT BY`, `HAVING`, aggregates in the recursive branch | Prohibited |
| Duplicate CTE name in the `WITH` list | Prohibited |

The additional standard clauses `SEARCH DEPTH FIRST`, `SEARCH BREADTH FIRST`, and
`CYCLE` are not supported in a recursive CTE.

Column type and precision are determined by the anchor branch; recursive-branch
values are converted to them. The previous row is not written back into the base
table: recursion works on an intermediate set.

Maximum recursion depth is controlled by `RECURSION_LEVEL_MAXIMUM`: the default
is 1000, the minimum is 1, and the maximum is `4294967295`. Exceeding it returns
`ERR-3144A`.

In the checked build, a recursive branch with an inner join executed, as did an
ordinary `LEFT JOIN`; the text of `ERR-31447` still states a general `JOIN`
prohibition. Until this inconsistency is clarified, prefer a simple direct
self-reference without joins for recursion.

## 6. FROM and joins

### 6.1. Table references

```sql
table_reference:
    [schema.]table
      [PARTITION (partition)]
      [PIVOT (...) | UNPIVOT ...]
      [[AS] alias]
  | (select_or_with_select_statement)
      [PIVOT (...) | UNPIVOT ...]
      [[AS] alias]
  | LATERAL (select_or_with_select_statement)
      [PIVOT (...) | UNPIVOT ...]
      [[AS] alias]
  | table [[AS] alias]
      { INNER | LEFT [OUTER] | RIGHT [OUTER] | FULL [OUTER] }
      JOIN table [[AS] alias] ON expression
  | table [[AS] alias]
      { CROSS | OUTER } APPLY single_table_reference [[AS] alias]
  | remote_table@link [[AS] alias]
  | REMOTE_TABLE(link, 'remote_query') [[AS] alias]
  | TABLE(table_function_argument) [[AS] alias]
```

`PARTITION(partition)` selects one partition of a partitioned table. This form
does not apply to an ordinary non-partitioned table. Reading a partition requires
no privilege beyond `SELECT` on the table.

A source can be a table, view, synonym, queue, inline view, table function, or
remote table. Fixed/dump tables and performance views are covered under internal
forms.

### 6.2. ANSI joins

```sql
left_reference
[INNER] JOIN right_reference ON condition

left_reference
{ LEFT | RIGHT | FULL } [OUTER] JOIN right_reference ON condition
```

`OUTER` is optional. `ON` is mandatory for every `JOIN` form and must be a
predicate. Aggregate functions and sequences are prohibited in `ON`. LOB columns
cannot participate in a join condition; comparing them produces the conversion
error `ERR-2100C`.

| Form | Result |
|---|---|
| `INNER JOIN` / `JOIN` | Matching rows only |
| `LEFT OUTER JOIN` | All left rows; missing right values are `NULL` |
| `RIGHT OUTER JOIN` | All right rows; missing left values are `NULL` |
| `FULL OUTER JOIN` | Union of both sides, with `NULL` for missing rows |

```sql
SELECT a.id, a.val, b.val
FROM A a
LEFT OUTER JOIN B b ON a.id = b.id
ORDER BY a.id;
```

`CROSS JOIN`, `NATURAL JOIN`, `JOIN ... USING`, `STRAIGHT_JOIN`, and a
`PARTITION` clause with multiple partitions are not supported. A Cartesian
product is written with a comma: `FROM A, B`.

Semi join and anti join are not separate syntax keywords; they are execution
strategies for `EXISTS`/`IN` and `NOT EXISTS`/`NOT IN`. A semi join returns each
left-side row at most once even when several right-side rows match; an anti join
returns left-side rows with no right-side match.

### 6.3. Comma joins and Oracle outer join

A comma between sources denotes a Cartesian product; the join is normally
specified in `WHERE`:

```sql
SELECT a.id, a.val, b.val
FROM A a, B b
WHERE a.id = b.id;
```

The legacy Oracle `(+)` operator is also supported after a column reference:

```sql
SELECT a.id, a.val, b.val
FROM A a, B b
WHERE a.id = b.id (+)
ORDER BY a.id;
```

This example is equivalent to `LEFT OUTER JOIN`. The `(+)` operator is not
allowed in the target list. Explicit ANSI joins are preferable for new queries:
they show the outer-join direction more clearly and are easier to validate.

### 6.4. LATERAL, CROSS APPLY, and OUTER APPLY

`LATERAL` allows an inline view to reference sources that precede it in the same
`FROM`:

```sql
SELECT a.id, x.val
FROM A a,
     LATERAL (SELECT b.val FROM B b WHERE b.id = a.id) x
ORDER BY a.id;
```

The comma before `LATERAL` gives inner semantics: `A` rows without a match are
not returned. `CROSS APPLY` is equivalent:

```sql
SELECT a.id, x.val
FROM A a
CROSS APPLY (SELECT b.val FROM B b WHERE b.id = a.id) x
ORDER BY a.id;
```

`OUTER APPLY` preserves left-side rows and fills missing right-side columns with
`NULL`:

```sql
SELECT a.id, x.val
FROM A a
OUTER APPLY (SELECT b.val FROM B b WHERE b.id = a.id) x
ORDER BY a.id;
```

Restrictions:

- the right side of `APPLY` is one source reference, not a comma-separated list;
- `APPLY` does not use `ON`; the condition belongs inside the inline view;
- specifying both `LATERAL` and `APPLY` for one source is prohibited;
- a forward reference to a later `FROM` source is unavailable;
- `RIGHT OUTER JOIN` and `FULL OUTER JOIN` between a correlated lateral view and
  the left object are prohibited (`ERR-31409`).

In the checked DBVM build, a fixed table, `PIVOT`, and `UNPIVOT` inside a lateral
view execute successfully.

### 6.5. Inline views

```sql
(SELECT ... [ORDER BY ...] [LIMIT ...] [LOOP ...]) [[AS] alias]
```

An inline view is a source whose columns are the inner query's result columns.
An alias is generally needed to refer to them. An inner `ORDER BY` is allowed,
but without an outer `ORDER BY` it does not guarantee final result order.

```sql
SELECT q.id, q.val
FROM (SELECT id, val FROM T WHERE grp = 1) q
ORDER BY q.id;
```

### 6.6. Table functions

```sql
TABLE(function_call)
TABLE(schema.function_call)
TABLE(collection_expression)
TABLE(VC2COLL(expression [, ...]))
```

In the current implementation, a table function returns:

- an `ASSOCIATIVE ARRAY` of a scalar type;
- a `LIST`;
- a `RECORD`/`ROW TYPE`;
- an `ASSOCIATIVE ARRAY` of records.

An array of scalars and a list produce one column named `COLUMN_VALUE`. A record
produces columns named after its fields. An empty collection produces zero rows.

```sql
SELECT * FROM TABLE(F_ARR(3)) ORDER BY 1;
SELECT * FROM TABLE(VC2COLL('a', 'b')) ORDER BY 1;
```

Ordinary scalar functions in `FROM` without `TABLE(...)` are not supported.
Instability in long query sequences is described under
[Open issues](#19-open-issues-and-defects).

### 6.7. Remote tables

Two working forms:

```sql
SELECT * FROM remote_table@link [[AS] alias];
SELECT * FROM REMOTE_TABLE(link, 'remote SELECT statement') [[AS] alias];
```

`link` is a database-link name and `remote_table` is a table name on the remote
side. In `REMOTE_TABLE`, the query is passed as a string literal. Result metadata
is obtained remotely, so column count and names are determined by the remote
query.

Local plan caching is disabled for remote tables. `REMOTE_TABLE_STORE` appears in
the grammar but is rejected with a syntax error in the checked build; it should
not be used.

## 7. WHERE and subqueries

`WHERE` filters rows before grouping, aggregation, window functions, and sorting.
Aggregate functions directly in `WHERE` are prohibited; use `HAVING` to filter
groups. Sequences are prohibited in `WHERE`.

Subqueries are allowed:

- as scalar target expressions;
- in comparisons with `ALL`/`ANY`/`SOME`;
- in `IN`/`NOT IN`;
- in `EXISTS`/`NOT EXISTS` and `UNIQUE`;
- as correlated conditions referencing the current outer query;
- as an inline view in `FROM`;
- with their own `WITH`.

A scalar subquery returns `NULL` if there are no rows and raises `ERR-31002` if
there is more than one row. A subquery in `GROUP BY` is prohibited. `ORDER BY` is
not placed inside a scalar subquery; use an inline view for ordering. `LIMIT`
inside a subquery is allowed.

```sql
SELECT id, (SELECT MAX(n) FROM T) AS max_n FROM T;

SELECT id
FROM T
WHERE EXISTS (SELECT 1 FROM B b WHERE b.id = T.id)
ORDER BY id;

SELECT id
FROM T
WHERE n > ANY (SELECT n FROM T WHERE id IN (1, 2))
ORDER BY id;
```

## 8. GROUP BY and HAVING

### 8.1. Ordinary grouping

```sql
GROUP BY expression [, ...]
HAVING expression
```

`GROUP BY` accepts columns and computed expressions. The following are not
allowed:

- aliases from the `SELECT` list;
- ordinal positions: `GROUP BY 1` means the constant `1`, not the first column;
- aggregate functions;
- subqueries;
- sequences;
- LOB, binary/geometry, `_PROWID`;
- lists, logical conditions, and comparisons;
- `BOOLEAN`, `ROW`, `RECORD`, `ASSOCIATIVE ARRAY`, and `REF CURSOR`.

With `GROUP BY`, the `SELECT` list can contain constants, grouping expressions,
aggregates, and functions of them. A column that is neither grouped nor used in
an aggregate produces `ERR-3105C`.

If `GROUP BY` is absent but an aggregate or `HAVING` is present, the whole result
is one group. `SELECT COUNT(*) FROM T HAVING COUNT(*) > 1` is valid. The opposite
case — a non-aggregate column next to an aggregate without `GROUP BY` — is not
valid.

`HAVING` runs after grouping and must also be a predicate. It can contain
aggregates and grouping expressions. A nested aggregate in the `SELECT` list is
rejected in the checked build; constructs such as `SUM(SUM(n))` should not be
used without separate verification.

### 8.2. Aggregate functions

General form:

```sql
function_name([ALL | DISTINCT] expression)
function_name(*)          -- for COUNT
COUNT(ALL *)
```

Main groups:

| Functions | Purpose |
|---|---|
| `COUNT`, `SUM`, `AVG`, `MIN`, `MAX` | Count, sum, average, minimum, maximum |
| `STDDEV`, `STDDEV_POP`, `STDDEV_SAMP` | Standard deviation |
| `VARIANCE`, `VAR_POP`, `VAR_SAMP` | Variance |
| `COVAR_POP`, `COVAR_SAMP`, `CORR` | Covariance and correlation |
| `STATS_ONE_WAY_ANOVA(group_expr, value_expr [, option])` | One-way analysis of variance; `option` selects the returned statistic |
| `GROUP_CONCAT` | String concatenation |
| `LISTAGG`, `MEDIAN`, `PERCENTILE_CONT`, `PERCENTILE_DISC` | Ordered aggregates, normally with `WITHIN GROUP` |
| `RANK`, `PERCENT_RANK`, `CUME_DIST` | Hypothetical aggregates with `WITHIN GROUP` |

Aggregates ignore `NULL`, except `COUNT(*)`, which counts rows. On an empty set,
`COUNT` returns 0 and the other ordinary aggregates return `NULL`. `DISTINCT`
inside an aggregate removes duplicate arguments before evaluation.

For `STATS_ONE_WAY_ANOVA`, the third argument is a string constant: the default
is `SIG`; `SUM_SQUARES_BETWEEN`, `SUM_SQUARES_WITHIN`, `DF_BETWEEN`, `DF_WITHIN`,
`MEAN_SQUARES_BETWEEN`, `MEAN_SQUARES_WITHIN`, and `F_RATIO` are also accepted.

### 8.3. ROLLUP, CUBE, and GROUPING SETS

```sql
GROUP BY expression [, ...] [WITH ROLLUP]
GROUP BY ROLLUP(expression [, ...]) [other_normal_expression ...]
GROUP BY CUBE(expression [, ...]) [other_normal_expression ...]
GROUP BY GROUPING SETS
       (grouping_element [, grouping_element ...])
```

A `grouping_element` is an ordinary expression, `ROLLUP(...)`, `CUBE(...)`, or
`()`. Empty parentheses define the grand-total group.

| Form | Groups |
|---|---|
| Ordinary `GROUP BY a, b` | Only the `a, b` combination |
| `ROLLUP(a, b)` | `(a,b)`, `(a)`, `()` |
| `CUBE(a, b)` | `(a,b)`, `(a)`, `(b)`, `()` |
| `GROUPING SETS((a,b), (a), ())` | Only the specified combinations |
| `GROUP BY a, b WITH ROLLUP` | Equivalent to `ROLLUP(a, b)` over all expressions in the list |

`ROLLUP`, `CUBE`, and `GROUPING SETS` support composite items: several columns in
inner parentheses are treated as one grouping item:

```sql
ROLLUP((a, b), (c, d))         -- (a,b,c,d), (a,b), ()
CUBE((a, b), (c, d))           -- (a,b,c,d), (a,b), (c,d), ()
GROUPING SETS((a, b), (c, d))  -- only (a,b) and (c,d)
```

Expressions outside the extended form are combined with each of its grouping
sets. For example, `GROUP BY a, ROLLUP(b, c), d` produces `(a,d,b,c)`, `(a,d,b)`,
and `(a,d)`. For `n` items, `ROLLUP` creates `n+1` grouping sets and `CUBE` creates
`2^n`; a composite item counts as one item.

Restrictions:

- an extended `ROLLUP`, `CUBE`, or `GROUPING SETS` form can appear at most once in
  `GROUP BY`;
- `CUBE` permits at most 15 expressions; the server also limits expanded CUBE
  columns to 60;
- window functions cannot be combined with extended grouping in one query block;
- an aggregate that takes a subquery argument is prohibited in `ROLLUP` and
  `CUBE` (`ERR-31183`); it is allowed in `GROUPING SETS` and an ordinary query in
  the checked build;
- a nested aggregate with `GROUPING SETS` is prohibited (`ERR-3140C`);
- `GROUPING(expr)` returns 0 for a detail group and 1 for a rolled-up group;

```sql
SELECT grp, val, COUNT(*) AS cnt
FROM T
GROUP BY GROUPING SETS((grp, val), (grp), ())
ORDER BY grp, val;

SELECT grp, GROUPING(grp) AS g, COUNT(*) AS cnt
FROM T
GROUP BY ROLLUP(grp)
ORDER BY grp;
```

In the checked build, `GROUPING(grp)` outside `ROLLUP`/`CUBE`/`GROUPING SETS`
returns 0, although a separate error description calls this prohibited. For
total groups, `NULL` in a grouping value is an ordinary result; `GROUPING`
distinguishes a detail group containing `NULL` from a rolled-up group.

In the checked build, the prohibition applies to `ROLLUP` and `CUBE`, but
`GROUPING SETS` accepts such an aggregate.

In the checked build, `NULLS FIRST`/`NULLS LAST` in `ORDER BY` of the same block
as `GROUPING SETS` causes a syntax error. A working workaround is an outer query:

```sql
SELECT *
FROM (
    SELECT grp, val, COUNT(*) AS cnt
    FROM T
    GROUP BY GROUPING SETS((grp, val), (grp), ())
) q
ORDER BY grp NULLS LAST, val NULLS LAST;
```

## 9. Window functions

### 9.1. OVER syntax

```sql
analytic_function
OVER (
    [PARTITION BY expression [, ...]]
    [ORDER BY expression [ASC | DESC] [NULLS FIRST | NULLS LAST] [, ...]]
    [{ ROWS | RANGE } frame]
)
```

A window function is evaluated for each row within a partition. Without
`PARTITION BY`, the partition is the whole query-block result. Without an
explicit frame:

- with `ORDER BY`, the default frame runs from the start of the partition to the
  current row;
- without `ORDER BY`, the function generally works over the whole partition.

Restrictions:

- `OVER` is allowed only for supported aggregate/analytic functions;
- a window function is allowed in the `SELECT` list and `ORDER BY`, but not in
  `WHERE`, `ON`, `GROUP BY`, `HAVING`, `START WITH`, or `CONNECT BY`;
- the ranking functions `ROW_NUMBER`, `RANK`, `DENSE_RANK`, `NTILE`, `LAG`, and
  `LEAD` require `ORDER BY` inside `OVER`;
- arguments and `PARTITION BY`/`ORDER BY` expressions cannot contain another
  window function;
- LOB, binary/geometry, and lists in partition expressions are prohibited;
- an explicit frame requires `ORDER BY` inside `OVER` and is not accepted by
  every analytic function; an unsupported function is rejected;
- named windows (`WINDOW w AS ...`), `GROUPS`, `EXCLUDE`, and `FILTER` are not
  supported.

`QUALIFY` is also unsupported. To filter a window-function result, put the query
with `OVER` in an outer inline view and apply the condition in the outer `WHERE`.

```sql
SELECT id, grp,
       ROW_NUMBER() OVER (PARTITION BY grp ORDER BY id) AS rn,
       SUM(n) OVER (PARTITION BY grp ORDER BY id
                    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running
FROM T
ORDER BY id;
```

### 9.2. Window frames

```sql
{ ROWS | RANGE }
{ BETWEEN start_point AND end_point
  | start_point }

start_point:
    UNBOUNDED PRECEDING
  | CURRENT ROW
  | number PRECEDING
  | number FOLLOWING
  | INTERVAL number { DAY | YEAR | HOUR | MONTH | MINUTE | SECOND }
        { PRECEDING | FOLLOWING }

end_point:
    UNBOUNDED FOLLOWING
  | CURRENT ROW
  | number PRECEDING
  | number FOLLOWING
  | INTERVAL number { DAY | YEAR | HOUR | MONTH | MINUTE | SECOND }
        { PRECEDING | FOLLOWING }
```

`ROWS` counts physical rows; `RANGE` uses a value range based on the `ORDER BY`
expression. Interval bounds are allowed for `RANGE`, but not for `ROWS`. A
negative number is not written in a bound: direction is specified by
`PRECEDING`/`FOLLOWING`.

The short form `ROWS 2 PRECEDING` means `BETWEEN 2 PRECEDING AND CURRENT ROW`.
The start cannot be after the end; for example, `BETWEEN 1 FOLLOWING AND 1
PRECEDING` returns `ERR-313A1`.

### 9.3. Functions

| Function | Arguments and behavior |
|---|---|
| `ROW_NUMBER()` | Sequential row number within the partition |
| `RANK()` | Rank with gaps after equal values |
| `DENSE_RANK()` | Rank without gaps |
| `NTILE(n)` | Distributes partition rows into `n` groups |
| `LAG(expr [, offset [, default]])` | Value from a previous row; default offset 1 |
| `LEAD(expr [, offset [, default]])` | Value from a following row; default offset 1 |
| `FIRST_VALUE(expr)` | First value in the frame |
| `LAST_VALUE(expr)` | Last value in the frame |
| `NTH_VALUE(expr, n)` | Value at position `n` from the start of the frame; `n >= 1` |
| `RATIO_TO_REPORT(expr)` | Ratio of a value to the partition sum; `ORDER BY` inside `OVER` is prohibited |
| `SUM`, `AVG`, `MIN`, `MAX`, `COUNT`, `MEDIAN`, `GROUP_CONCAT`, `LISTAGG`, `PERCENTILE_CONT`, `PERCENTILE_DISC`, `CORR`, `COVAR_POP`, `COVAR_SAMP`, `STDDEV`, `STDDEV_POP`, `STDDEV_SAMP`, `VARIANCE`, `VAR_POP`, `VAR_SAMP` | Evaluated over the frame |

`LAG`, `LEAD`, `FIRST_VALUE`, `LAST_VALUE`, and `NTH_VALUE` accept `IGNORE NULLS`
before `OVER`:

```sql
SELECT id,
       LAG(n) IGNORE NULLS OVER (ORDER BY id) AS prev_n,
       FIRST_VALUE(val) IGNORE NULLS OVER (ORDER BY id) AS first_val
FROM T
ORDER BY id;
```

Equivalent registered names `LAG_IGNORE_NULLS`, `LEAD_IGNORE_NULLS`,
`FIRST_VALUE_IGNORE_NULLS`, `LAST_VALUE_IGNORE_NULLS`, and `NTH_VALUE_IGNORE_NULLS`
are also supported. In the checked build, `FIRST_VALUE_IGNORE_NULLS(...) OVER` and
`LAG_IGNORE_NULLS(...) OVER` execute.

### 9.4. WITHIN GROUP and KEEP

`WITHIN GROUP` specifies separate ordering for an ordered aggregate:

```sql
LISTAGG(val, ',') WITHIN GROUP (ORDER BY id) AS vals
PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY n) AS median
PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY n) AS percentile
RANK(n) WITHIN GROUP (ORDER BY n) AS hypothetical_rank
```

`WITHIN GROUP` accepts `ASC`/`DESC` and `NULLS FIRST`/`NULLS LAST`. It does not
replace `OVER`: the former functions are aggregates that order the whole group.

`LISTAGG`, `PERCENTILE_CONT`, and `PERCENTILE_DISC` can also be used as window
functions, but require the combination `WITHIN GROUP ... OVER (...)`. In
particular, `LISTAGG(...) OVER (...)` without `WITHIN GROUP` returns `ERR-21064`.
`GROUP_CONCAT` and `MEDIAN` accept `OVER` without `WITHIN GROUP`.

`KEEP` selects the first or last value within a group according to a ranking:

```sql
MIN(val) KEEP (DENSE_RANK FIRST ORDER BY id) AS first_val
MAX(val) KEEP (DENSE_RANK LAST ORDER BY id DESC) AS last_val
```

Only `DENSE_RANK FIRST` and `DENSE_RANK LAST` are allowed. `KEEP` is supported
for compatible `MIN`, `MAX`, `SUM`, `AVG`, `COUNT`, `VARIANCE`, and `STDDEV`
aggregates; `ORDER BY` inside `OVER` is prohibited for a `KEEP` variant. The
`ORDER BY` list inside `KEEP` is limited to 32 expressions.

## 10. Hierarchical queries

```sql
SELECT ...
FROM table_or_view
[WHERE ...]
[START WITH condition
 CONNECT BY condition [IGNORE LOOP]
 | CONNECT BY [NOCYCLE] condition [IGNORE LOOP] [START WITH condition]]
[GROUP BY ...]
[HAVING ...]
[ORDER [SIBLINGS] BY ...]
```

`START WITH` is optional and can appear before or after `CONNECT BY`. `CONNECT BY`
defines the transition from a parent row to a child row. `PRIOR` marks a value
from the parent row.

If `START WITH` is absent, every source row is a root; the same row can therefore
appear several times along different paths. Ordinary `ORDER BY` and `GROUP BY`
replace hierarchical order with their normal processing order; `ORDER SIBLINGS
BY` preserves the tree and sorts siblings only.

```sql
SELECT id, parent_id, LEVEL,
       CONNECT_BY_ISLEAF AS leaf,
       CONNECT_BY_ROOT name AS root_name,
       SYS_CONNECT_BY_PATH(name, '/') AS path
FROM HIER
START WITH parent_id IS NULL
CONNECT BY PRIOR id = parent_id
ORDER BY id;
```

| Facility | Behavior |
|---|---|
| `LEVEL` | `BIGINT`; the root row is level 1 |
| `PRIOR expr` | Parent-row expression |
| `CONNECT_BY_ROOT column` | Column value in the root of the current hierarchy |
| `CONNECT_BY_ISLEAF` | 1 for a leaf, 0 for a row with children |
| `SYS_CONNECT_BY_PATH(expr, delimiter)` | Path from the root to the current row |
| `CONNECT BY NOCYCLE` | Do not expand rows already encountered |
| `IGNORE LOOP` | Equivalent loop suppression |
| `ORDER SIBLINGS BY` | Sorts siblings without breaking the tree |

`SYS_CONNECT_BY_PATH` returns `VARCHAR` with the size of the
`SYS_CONNECT_BY_PATH_PRECISION` property: the default is 4000 and the range is
1…32000.

Restrictions:

- without `NOCYCLE`/`IGNORE LOOP`, a detected cycle produces `ERR-311A4`;
- `PRIOR` requires `CONNECT BY`; without it, `ERR-311A3` is returned;
- `PRIOR` and aggregates are prohibited in `START WITH`;
- aggregates are prohibited in `CONNECT BY`;
- a scalar subquery in a `CONNECT BY` condition is allowed in the checked build;
- `LEVEL` is allowed in `SELECT`, `WHERE`, `ORDER BY`, `GROUP BY`, and `HAVING`;
- `CONNECT_BY_ISLEAF` is prohibited in `START WITH` and `CONNECT BY`;
- `CONNECT_BY_ROOT` and `SYS_CONNECT_BY_PATH` require `CONNECT BY` and are
  prohibited inside `START WITH`/`CONNECT BY`;
- `ORDER SIBLINGS BY` is allowed only for a hierarchical query; pseudocolumns
  are prohibited in it;
- `FOR UPDATE` with hierarchy and LOB predicates is restricted.

In the checked build, a hierarchical query worked over both a view and an inline
view. `JOIN` forms and scalar subqueries in `CONNECT BY` also execute. The
meaning of `PRIOR` in a multi-table query requires particular care; use one source
for an unambiguous tree.

## 11. PIVOT and UNPIVOT

### 11.1. PIVOT

```sql
table [PARTITION (...)]
PIVOT (
    aggregate(expression) [[AS] aggregate_alias]
  [, aggregate(expression) [[AS] aggregate_alias] ...]
    FOR column
    IN (constant [[AS] value_alias]
       [, constant [[AS] value_alias] ...])
)
[[AS] alias]
```

`PIVOT` turns values of one column into result columns. Columns not involved in
`FOR`/`IN` remain in the result and form the row grouping. Only aggregate
functions, including `COUNT(*)`, are allowed. There is one `FOR` column;
parentheses around it are optional. `IN` values are constants with an optional
unary `+` or `−`; binary arithmetic expressions (`10+0`, `10*1`) are not
accepted.

```sql
SELECT *
FROM PIV
PIVOT(SUM(q1) FOR q1 IN (10 AS q10, 11 AS q11))
ORDER BY id;

SELECT *
FROM PIV
PIVOT(SUM(q1) AS s, COUNT(*) AS c
      FOR q1 IN (10 AS q10, 11 AS q11))
ORDER BY id;
```

Generated-column naming rules:

| Aggregate alias | Value alias | Column name |
|---|---|---|
| Absent | Absent | `IN` value |
| Present | Absent | `value_aggregate_alias` |
| Absent | Present | Value alias |
| Present | Present | `value_alias_aggregate_alias` |

If several aggregates are used without aliases, names can collide; the server
returns `ERR-31343`. Explicit aggregate and value aliases remove the ambiguity.
Generated names are limited to 128 bytes.

### 11.2. UNPIVOT

```sql
table
UNPIVOT [INCLUDE NULLS | EXCLUDE NULLS]
(
    (value_column [, ...])
    FOR (measure_column [, ...])
    IN ((source_column [, ...]) [AS (constant_alias [, ...])]
       [, (source_column [, ...]) [AS (constant_alias [, ...])] ...])
)
[[AS] alias]
```

Parentheses around single `value_column` and `measure_column` names are optional.
`UNPIVOT` turns several source columns into rows; the remaining columns are
repeated for each generated row. `EXCLUDE NULLS` is the default: no row is
created when all values for the current item are `NULL`. `INCLUDE NULLS`
preserves them.

```sql
SELECT *
FROM PIV
UNPIVOT(qval FOR qname IN (q1 AS 'Q1', q2 AS 'Q2', q3 AS 'Q3'))
ORDER BY id, qname;

SELECT *
FROM PIV
UNPIVOT INCLUDE NULLS
       (qval FOR qname IN (q1 AS 'Q1', q2 AS 'Q2', q3 AS 'Q3'))
ORDER BY id, qname;
```

If `AS` is absent, the source-column name becomes the label. A label alias is a
constant or constant arithmetic expression, usually a string. The numbers of
value, measure, and source columns in each `IN` item must match; otherwise
`ERR-3142D` is returned. A source column transformed by `UNPIVOT` cannot then be
selected directly as a column of the transformed source (`ERR-3142E`).

One source permits either `PIVOT` or `UNPIVOT`, not both simultaneously. There is
no `PIVOT XML` form.

## 12. ORDER BY

```sql
ORDER BY expression [ASC | DESC] [NULLS FIRST | NULLS LAST] [, ...]
ORDER SIBLINGS BY expression [ASC | DESC] [NULLS FIRST | NULLS LAST] [, ...]
```

Rules:

- a positive integer literal denotes a position in the `SELECT` list;
- a position outside the range returns `ERR-3105E`;
- the default direction is `ASC`;
- a target-column alias is allowed and expands to the target expression;
- with `GROUP BY`, constants, group expressions, aggregates, and combinations of
  them are allowed;
- with `DISTINCT`, a selected expression, constant, scalar subquery, or
  combination of selected expressions is allowed; every referenced column must
  appear in the `SELECT` list;
- after a set operator, only an output-column name or position is allowed;
- `ORDER BY` appears once for the whole `SELECT`; it is not placed inside a scalar
  subquery, while an inline view may have its own `ORDER BY`;
- `NULLS FIRST`/`NULLS LAST` specify NULL placement unambiguously. Without an
  explicit option, NULLs are last in a sort that does not use an index. When an
  ascending index is used, NULLs are also last for `ASC` but become first for
  `DESC`;
- constant sort keys are removed from the plan;
- without `ORDER BY`, order is not guaranteed.

LOB, binary/geometry, `_PROWID`, `BOOLEAN`, `ROW`, `RECORD`, `ASSOCIATIVE ARRAY`,
`REF CURSOR`, lists, logical conditions, comparisons, and a subquery returning
more than one column are prohibited in `ORDER BY`.

```sql
SELECT id, val FROM T ORDER BY id DESC NULLS LAST;
SELECT id AS ident FROM T ORDER BY ident;
SELECT grp, COUNT(*) AS cnt FROM T GROUP BY grp ORDER BY cnt DESC;
```

## 13. TOP, LIMIT, and LOOP

### 13.1. TOP

```sql
SELECT [ALL | DISTINCT] TOP number target_list ...
SELECT [ALL | DISTINCT] TOP (number) target_list ...
SELECT [ALL | DISTINCT] TOP 100 PERCENT target_list ...
```

`TOP n` keeps the first `n` rows of a query block after its normal processing.
`TOP 0` returns zero rows. `TOP 100 PERCENT` removes the limit. `TOP ALL` is not
supported. The argument `n` is a non-negative integer, literal, or PSM/host
variable; an arbitrary arithmetic expression is not accepted in `TOP`.

`TOP` appears inside each `SELECT` block, so in a set query it can apply to
individual branches. Use `LIMIT` to limit the whole result. Combining `TOP` and
`LIMIT` in one statement produces a syntax error in the checked build. There are
no `FETCH FIRST`, `FETCH NEXT`, or `OFFSET ... FETCH` forms; use only `TOP` or
`LIMIT` to restrict rows.

### 13.2. LIMIT

```sql
LIMIT count
LIMIT start, count
LIMIT count OFFSET start
```

The number must be a non-negative integer convertible to `BIGINT`. An expression,
PSM variable, or host variable is allowed where that context is supported;
sequences and subqueries are prohibited in `LIMIT`.

**In DBVM, `LIMIT` specifies 1-based row numbers, not the standard
`offset,count` pair.**

| Form | Returned row range |
|---|---|
| `LIMIT 2` | Rows 1 and 2 |
| `LIMIT 2, 2` | Rows 2 and 3 |
| `LIMIT 2 OFFSET 2` | Rows 2 and 3 |
| `LIMIT 2 OFFSET 1` | Rows 1 and 2; the first row is not skipped |
| `LIMIT 0` | No rows |
| `LIMIT 2, 0` | No rows |

In the two-value form, the first value is the starting 1-based position and the
second is the number of rows. The starting position must be greater than 0.
Therefore `LIMIT 0, 2` and `LIMIT 2 OFFSET 0` return `ERR-31009`. Negative values
are also invalid.

`LIMIT` runs after `ORDER BY`, when present:

```sql
SELECT id FROM T ORDER BY id LIMIT 2, 2;  -- id = 2, 3
```

Without `ORDER BY`, selecting the first rows is nondeterministic. In a set query,
`LIMIT` applies to the whole result after the set operators.

### 13.3. LOOP

`LOOP expression` is an internal alternative to `LIMIT`, used when transforming
`UNPIVOT` and table functions:

```sql
select_statement LOOP expression
```

It cannot be combined with `LIMIT` in one statement. Sequences and subqueries are
prohibited in the `LOOP` expression. Direct user use of `LOOP` with an integer
produces `ERR-21013` in the checked build; the form should be considered
internal, not an application row generator.

## 14. FOR UPDATE, FOR MOVE AND DELETE, and WITH READ ONLY

### 14.1. FOR UPDATE

```sql
select_statement
FOR UPDATE [NOWAIT | WAIT number [SEC | MSEC | USEC]]
```

This locks selected rows until the transaction ends. Only `SELECT` on the source
table is required. For a simple view, the lock applies to its underlying rows.

| Wait option | Value |
|---|---|
| No `NOWAIT`/`WAIT` | Wait without an explicit limit |
| `NOWAIT` | Do not wait; return an error on conflict |
| `WAIT n` | Wait `n` seconds |
| `WAIT n SEC` / `SECOND` | Seconds |
| `WAIT n MSEC` / `MILLISECOND` | Milliseconds |
| `WAIT n USEC` / `MICROSECOND` | Microseconds |

Restrictions:

- `FOR UPDATE` appears only on the main query, not inside a subquery;
- `DISTINCT`, `GROUP BY`, `HAVING`, aggregates, and set operators are prohibited;
- joins and multiple `FROM` sources are prohibited;
- `ORDER BY`, `TOP`, and `LIMIT` are not themselves prohibited;
- `OF column`, `FOR SHARE`, `SKIP LOCKED`, and `NOWAIT` with a table list are not
  supported.

### 14.2. FOR MOVE AND DELETE

```sql
select_statement FOR MOVE AND DELETE
```

This form is intended for selective retrieval and deletion of queue messages. In
`INSERT ... SELECT`, it moves messages into the target table. An ordinary `SELECT`
from a queue only reads messages, while `FOR UPDATE` locks them without retrieving
them. Details appear in
[DML — DEQUEUE](dml.md#8-dequeue-and-message-retrieval).

In the current build, the form is not restricted to queues and deletes rows from
an ordinary table. Until fixed, use it only for queues.

### 14.3. WITH READ ONLY

The grammar accepts the suffix `WITH READ ONLY` after the main query, including
after `FOR UPDATE`:

```sql
SELECT id FROM T WITH READ ONLY;
```

For a standalone `SELECT`, this suffix neither makes the transaction read-only
nor changes the result. Its meaning is used when creating a view, where
`WITH READ ONLY` prohibits DML through the view; see [DDL](ddl.md).

## 15. SELECT in PSM: INTO and BULK COLLECT INTO

Inside a stored procedure, function, or package, `SELECT` can assign its result to
variables:

```sql
SELECT expression [, ...]
INTO variable [, ...]
FROM ...;

SELECT expression [, ...]
BULK COLLECT INTO collection_variable [, ...]
FROM ...;
```

`INTO` appears immediately after the first `SELECT` list, before `FROM`. An
ordinary `SELECT` in PSM without `INTO` is not allowed; use a cursor or
`EXECUTE IMMEDIATE` to read without assignment.

Outside PSM, `INTO` is intended for output host variables (`:name` or `?`) bound
by the client API or precompiler. This form is not used in interactive iSQL
without variable binding.

Rules:

- the number of target expressions and variables must match;
- one `RECORD`/`ROW TYPE` variable can correspond to several target columns if
  its field count matches;
- `BULK COLLECT INTO` variables must be `ASSOCIATIVE ARRAY` values; array
  elements can be scalars or records;
- without `BULK COLLECT`, the query must return at most one row: zero rows raise
  `NO_DATA_FOUND`, and more than one raises `TOO_MANY_ROWS`;
- the variable must be writable; a constant or `IN` parameter is not suitable;
- `INTO` in the right branch of a set operator and inside a subquery is not
  allowed;
- `SELECT ... FOR UPDATE` can be used inside PSM and in a cursor declaration.

```sql
CREATE OR REPLACE PROCEDURE P_SELECT_INTO
AS
    v INTEGER;
    s VARCHAR(20);
    TYPE t_arr IS TABLE OF INTEGER INDEX BY INTEGER;
    a t_arr;
BEGIN
    SELECT 1 INTO v FROM DUAL;
    SELECT COUNT(*) INTO v FROM T;
    SELECT id BULK COLLECT INTO a FROM T;
    SELECT val INTO s FROM T WHERE id = 1;
END;
/
```

Full PSM and cursor syntax appears in [PSM](psm.md).

## 16. Pseudocolumns

| Name | Type | Behavior |
|---|---|---|
| `ROWNUM` | `BIGINT` | 1-based row number of the query block before sorting |
| `LEVEL` | `BIGINT` | Hierarchy level; 0 outside a hierarchy |
| `CONNECT_BY_ISLEAF` | `BIGINT` | 1 for a leaf, 0 for an internal node |
| `PRIOR` | Operator | Marks the parent expression in `CONNECT BY` |
| `_PROWID` | Hidden row identifier | Allowed in a simple query, but not in `DISTINCT`, `GROUP BY`, `ORDER BY`, or set operators |

`ROWNUM` numbers rows that have passed the other `WHERE` conditions, not physical
table positions. Therefore `WHERE id = 4 AND ROWNUM = 1` can return `id = 4` if
it is the first matching row. `ROWNUM > 1` is never true: the check runs before
the number is incremented. Each set-query branch has its own numbering.

```sql
SELECT ROWNUM, id FROM T WHERE ROWNUM <= 2 ORDER BY id;
SELECT id FROM T WHERE id > 1 AND ROWNUM <= 2 ORDER BY id;
```

`LEVEL` is 0 outside a hierarchy. In a hierarchy, the root is 1, children are 2,
and so on. `CONNECT_BY_ISLEAF`, `CONNECT_BY_ROOT`, and `SYS_CONNECT_BY_PATH`
without `CONNECT BY` produce errors.

The internal `LOOP_LEVEL` and `LOOP_VALUE` values are used only by transformed
table-function and `UNPIVOT` queries; see
[Internal forms](#17-internal-and-service-forms).

## 17. Internal and service forms

The following constructs are not ordinary application `SELECT` syntax.

### 17.1. LOOP_VALUE and LOOP_LEVEL

`LOOP` repeats a row for an intermediate plan. Inside such a query, the following
are available:

- `LOOP_LEVEL` — `BIGINT`, the current repetition index;
- `LOOP_VALUE` — the collection-expression value.

A user-written `LOOP 3` produces `ERR-21013` in the checked build, although the
grammar and error messages permit integer types. Do not use this form directly.

### 17.2. Dump tables

```sql
D$dump_table(object [, object ...]) [[AS] alias]
```

The dump-table name must start with `D$`. List items are object identifiers,
`schema.object` forms, or integer identifiers; `PARTITION(partition)` is allowed.
This is internal access to dump-table contents, not an ordinary application
table.

### 17.3. Shard forms

The shard executor grammar permits these prefixes before a query and inside it:

```sql
SHARD
NODE[META]
NODE[DATA]
NODE[DATA()]
NODE[DATA('node1' [, 'node2' ...])]
```

They can prefix the whole `SELECT`, act as a `shard_prefix(select_statement)`
wrapper in `FROM`, and appear in the internal forms:

```sql
LIMIT FOR SHARD shard_count
```

These forms route a query to shard nodes. They are not needed for ordinary reads
of a sharded table; syntax and examples also appear in
[DML — internal shard forms](dml.md#9-internal-shard-forms).

## 18. Errors

| Code | Cause |
|---|---|
| `ERR-2100C` | Inapplicable type conversion, notably when comparing LOBs in a join condition |
| `ERR-21064` | Required `WITHIN GROUP` missing for `LISTAGG`/`PERCENTILE_*` |
| `ERR-31001` | Syntax error or unsupported clause form |
| `ERR-31002` | A scalar subquery returned more than one row |
| `ERR-31009` | Invalid `LIMIT` value or range |
| `ERR-31031` | Table or view not found |
| `ERR-31058` | Column not found |
| `ERR-31059` | Ambiguous column name |
| `ERR-3105A` | After a set operator, `ORDER BY` names a column absent from the first branch |
| `ERR-3105B` | Duplicate target-column alias in `ORDER BY` |
| `ERR-3105C` | Target expression is not a group expression |
| `ERR-3105E` | Invalid position in `ORDER BY` |
| `ERR-31061` | Aggregate function in an invalid location |
| `ERR-31062` | Set-operator branches have different column counts |
| `ERR-31064` | `GROUP BY`/`HAVING` with `FOR UPDATE` |
| `ERR-31065` | Aggregate with `FOR UPDATE` |
| `ERR-31066` | `DISTINCT` or a set operator with `FOR UPDATE` |
| `ERR-3116A` | `NO_DATA_FOUND` in PSM `SELECT INTO` |
| `ERR-3116E` | `TOO_MANY_ROWS` in PSM `SELECT INTO` |
| `ERR-31185` | Subquery in an invalid location |
| `ERR-31183` | Subquery in a `ROLLUP`/`CUBE` aggregate |
| `ERR-311A3` | `PRIOR` without `CONNECT BY` |
| `ERR-311A4` | Cycle detected in a hierarchical query |
| `ERR-311B1` | Insufficient `SELECT`/`SELECT ANY TABLE` privilege |
| `ERR-311D5` | Expression in `WHERE`/`ON`/`HAVING` is not a predicate |
| `ERR-3111D` | Query internal-tuple limit exceeded |
| `ERR-31209` | More than 32 tables in one phrase |
| `ERR-31235` | Join with `FOR UPDATE` |
| `ERR-312E3` | Invalid window function or context |
| `ERR-31342` | Non-aggregate function in `PIVOT` |
| `ERR-31343` | Duplicate `PIVOT` column names |
| `ERR-31367` | Missing `ORDER BY` for a window ranking function |
| `ERR-31395` | Unsupported extended-grouping combination |
| `ERR-31396` | More than 15 expressions in `CUBE` |
| `ERR-313A1` | Invalid window frame |
| `ERR-31409` | `RIGHT`/`FULL OUTER JOIN` with a correlated lateral view |
| `ERR-3140C` | Nested aggregate with `GROUPING SETS` |
| `ERR-3141D` | Unsupported table-function result |
| `ERR-3142D` | Mismatched `UNPIVOT` argument counts |
| `ERR-3142E` | Invalid `UNPIVOT` source column |
| `ERR-31441` | Recursive CTE has no anchor branch |
| `ERR-31442` | More than one self-reference in the recursive branch |
| `ERR-31443` | Recursive CTE does not use `UNION ALL` |
| `ERR-31444` | Recursive CTE `UNION ALL` has other than two branches |
| `ERR-31446` | Recursive CTE has no column list |
| `ERR-31448` | Indirect self-reference instead of a direct `FROM` reference |
| `ERR-31449` | Duplicate CTE name |
| `ERR-3144A` | `RECURSION_LEVEL_MAXIMUM` reached |

Full descriptions appear in the [error-code reference](../error-codes.md).

## 19. Open issues and defects

1. **Table functions in long query sequences.** In one checked session,
   `SELECT * FROM TABLE(F_ARR(3)) ORDER BY 1` ended with an internal memory
   manager assertion, a server error, and a broken connection. An isolated
   rerun of the same query successfully returned `10`, `20`, `30`;
   `TABLE(VC2COLL(...))` and an empty array also succeeded. The cause of the
   instability is not established. Until localized, do not use table functions
   in a critical query sequence without stability testing.
2. **`GROUPING SETS` and `NULLS FIRST/LAST`.** Explicit NULL placement in
   `ORDER BY` of the same block as `GROUPING SETS` produces `ERR-31001` in the
   checked build. Ordinary `ORDER BY` without `NULLS` works; an outer inline view
   applies `NULLS FIRST/LAST` correctly.
3. **`ROWNUM` in a hierarchy.** The messages for `ERR-31298`/`ERR-31299` state
   that `ROWNUM` is prohibited in `START WITH`/`CONNECT BY`, but these forms are
   parsed and executed in the checked build; `START WITH ROWNUM = 1` returned
   duplicate rows. Do not use `ROWNUM` in hierarchical conditions.
4. **`GROUPING` outside extended grouping.** In the checked build,
   `GROUPING(grp)` with ordinary `GROUP BY grp` returns 0, although the
   description of `ERR-31393` requires `ROLLUP`/`CUBE`/`GROUPING SETS`. For
   portability, use the function only with extended grouping.
5. **Direct `LOOP` with an integer.** `SELECT LOOP_LEVEL, LOOP_VALUE FROM DUAL
   LOOP 3` returns `ERR-21013` (calculation stack overflow), although the error
   reference permits integer types. Treat `LOOP` as an internal form.
6. **Recursive CTEs and `JOIN`.** Inner and left joins in the recursive branch
   worked in the checked build, but `ERR-31447` contains the general text “JOIN
   is not allowed.” The check and message need to be reconciled; until then,
   avoid joins in recursion.
7. **Duplicate source aliases.** `SELECT COUNT(*) FROM T x, T x` executes, but
   referencing `x.id` produces `ERR-31059`. Always use unique aliases.
8. **`PRIOR` in `WHERE`.** This form produces `ERR-31001`. With `CONNECT BY`,
   `PRIOR` works in the `SELECT` list, the `CONNECT BY` condition, and `ORDER BY`;
   use `LEVEL` or ordinary columns for filtering.

[Back to section](README.md) · [Home](../../README.md)
