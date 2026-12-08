[Back to section](README.md) · [Home](../README.md)

# Performance tuning

The procedure for slow operation: measure, find the bottleneck, change one
property or query, verify the result, and roll back if necessary. Diagnostic
views are described in [monitoring](monitoring.md).

## Contents

1. [Method](#1-method)
2. [Waits and load](#2-waits-and-load)
3. [Plans and statistics](#3-plans-and-statistics)
4. [Plan cache](#4-plan-cache)
5. [Query memory](#5-query-memory)
6. [Buffer pool and disk](#6-buffer-pool-and-disk)
7. [Checkpoints and log](#7-checkpoints-and-log)
8. [Verification and rollback](#8-verification-and-rollback)
9. [Limitations](#9-limitations)
10. [Related documents](#10-related-documents)

## 1. Method

Tuning starts with a reproducible measurement:

1. Record the query or scenario, its execution time, and the row count.
2. Capture wait, cache, and memory metrics before the change.
3. Change one property or one query.
4. Repeat the measurement under the same conditions.
5. Keep the change only if the effect is confirmed.

Several simultaneous changes make the cause hard to find. Properties that are
not saved in `altibase.properties` return to the file values after a restart;
edit the file for a permanent effect.

## 2. Waits and load

Total waits since startup:

```sql
SELECT EVENT, TOTAL_WAITS, TOTAL_TIMEOUTS, TIME_WAITED
FROM V$SYSTEM_EVENT
WHERE TOTAL_WAITS > 0
ORDER BY TIME_WAITED DESC;
```

Key counters:

```sql
SELECT NAME, VALUE
FROM V$SYSSTAT
WHERE NAME IN (
    'execute success count',
    'prepare failure count',
    'memory table cursor full scan count',
    'memory table cursor index scan count',
    'data page read',
    'data page gets',
    'lock row retry count',
    'query timeout'
)
ORDER BY NAME;
```

The ratio of `data page read` to `data page gets` is the physical-read share
(buffer misses). The share served by the buffer pool is
`(data page gets - data page read) / data page gets`, reported by
`V$BUFFPOOL_STAT.HIT_RATIO`. Growing `lock row retry count` and `query timeout`
may indicate row contention and a too-tight timeout.

Growth of `TIME_WAITED` for `enq: TX - row lock contention, data row` indicates
row contention; growth of `enq: TX - allocate TXSEG entry` indicates
transaction-segment entry pressure. If `db file%` or `latch: buffer busy waits`
events dominate, check the buffer pool and disk.

## 3. Plans and statistics

Query plan in isql:

```sql
ALTER SESSION SET EXPLAIN PLAN = ONLY;

SELECT id, name
FROM app.items
WHERE id = 42;

ALTER SESSION SET EXPLAIN PLAN = OFF;
```

`ONLY` builds the plan without executing the query. In the plan, look for
`FULL SCAN` on tables with a selective predicate, high `COST`, and unnecessary
intermediate operations. If a predicate selects a small part of the rows but
the plan shows a full scan, check the index on that column.

Gather optimizer statistics after a bulk load or a significant data change:

```sql
EXEC GATHER_TABLE_STATS('APP', 'ITEMS');
EXEC GATHER_INDEX_STATS('APP', 'IDX_ITEMS_NAME');
```

`GATHER_TABLE_STATS` and `GATHER_INDEX_STATS` take a schema and object name;
`GATHER_DATABASE_STATS` gathers statistics for the whole database. Without
current statistics, the optimizer may choose an unsuitable plan.

## 4. Plan cache

Cache state:

```sql
SELECT MAX_CACHE_SIZE, CURRENT_CACHE_SIZE,
       CACHE_HIT_COUNT, CACHE_MISS_COUNT
FROM V$SQL_PLAN_CACHE;
```

If `CURRENT_CACHE_SIZE` is close to `MAX_CACHE_SIZE` and `CACHE_MISS_COUNT`
grows, increase the cache size:

```sql
ALTER SYSTEM SET SQL_PLAN_CACHE_SIZE = 134217728;
```

The value is in bytes; `134217728` is 128 MB. Check the new size:

```sql
SELECT MAX_CACHE_SIZE, CURRENT_CACHE_SIZE
FROM V$SQL_PLAN_CACHE;
```

To inspect plans and texts:

```sql
SELECT SQL_TEXT_ID, SQL_TEXT, CHILD_PCO_COUNT
FROM V$SQL_PLAN_CACHE_SQLTEXT
ORDER BY SQL_TEXT_ID;

SELECT SQL_TEXT_ID, PCO_ID, PLAN_STATE, HIT_COUNT, PLAN_SIZE
FROM V$SQL_PLAN_CACHE_PCO
ORDER BY HIT_COUNT DESC;
```

Resetting the cache removes all plans and causes statements to be parsed again:

```sql
ALTER SYSTEM RESET SQL_PLAN_CACHE;
```

The command requires `SYSDBA`. Use it after a bulk schema or statistics change
when the old plans are known to be stale.

## 5. Query memory

Sort and hash area sizes:

```sql
SELECT NAME, VALUE1
FROM V$PROPERTY
WHERE NAME IN ('SORT_AREA_SIZE', 'HASH_AREA_SIZE',
               'TOTAL_WA_SIZE', 'EXECUTE_STMT_MEMORY_MAXIMUM');
```

If complex queries constantly use temporary memory, increase
`SORT_AREA_SIZE` and `HASH_AREA_SIZE` gradually. `TOTAL_WA_SIZE` limits the
total memory for sorting and hashing, while `EXECUTE_STMT_MEMORY_MAXIMUM`
limits the memory of one executing statement.

Query timeout:

```sql
ALTER SYSTEM SET QUERY_TIMEOUT = 300;
```

A too-small timeout aborts valid long-running queries; a too-large one lets a
single query hold resources for a long time. A value of `0` means no timeout
limit.

## 6. Buffer pool and disk

Buffer pool efficiency:

```sql
SELECT POOL_SIZE, PAGE_SIZE, HIT_RATIO,
       GET_PAGES, READ_PAGES
FROM V$BUFFPOOL_STAT;
```

With a low `HIT_RATIO` and high `READ_PAGES`, increase `BUFFER_AREA_SIZE`:

```sql
ALTER SYSTEM SET BUFFER_AREA_SIZE = 268435456;
```

The value is in bytes; `268435456` is 256 MB. A larger buffer pool reduces
physical reads but increases process memory consumption.

For disk files, check automatic extension:

```sql
SELECT NAME, CURRSIZE, MAXSIZE, AUTOEXTEND
FROM V$DATAFILES
WHERE AUTOEXTEND = 1;
```

If a file has reached `MAXSIZE`, increase the limit:

```sql
ALTER TABLESPACE app_data ALTER DATAFILE '/data/app_data01.dbf'
    AUTOEXTEND ON NEXT 64M MAXSIZE 8G;
```

The path and file name must match an existing file from `V$DATAFILES`.

## 7. Checkpoints and log

Checkpoint frequency affects recovery work and I/O load:

```sql
SELECT NAME, VALUE1
FROM V$PROPERTY
WHERE NAME IN ('CHECKPOINT_INTERVAL_IN_SEC',
               'CHECKPOINT_INTERVAL_IN_LOG');
```

`CHECKPOINT_INTERVAL_IN_SEC` sets the interval in seconds, and
`CHECKPOINT_INTERVAL_IN_LOG` sets the interval in log records. More frequent
checkpoints shorten recovery but increase disk writes. Change the properties
based on measurements, not simultaneously.

## 8. Verification and rollback

After the change, repeat the original scenario and compare:

- query execution time and `V$STATEMENT.EXECUTE_TIME`;
- `TIME_WAITED` for the dominant event;
- `V$BUFFPOOL_STAT.HIT_RATIO`;
- `V$SQL_PLAN_CACHE.CACHE_MISS_COUNT`;
- memory usage in `V$MEMSTAT`.

To roll back a dynamic property, set the previous value with `ALTER SYSTEM SET`.
For a property changed in the file, restore the line and restart the server.

## 9. Limitations

- Tuning does not replace fixing inefficient SQL: more memory and cache only
  mask a full scan of large tables.
- `ALTER SYSTEM SET` does not save the value to the file.
- Some properties are applied only after a restart.
- `EXPLAIN PLAN` shows the optimizer estimate, not the actual execution time.
- Optimizer statistics become stale after bulk data changes.
- Resetting the plan cache temporarily increases statement parse time.

## 10. Related documents

- [Monitoring](monitoring.md) — sessions, locks, waits, and memory.
- [Configuration](../reference/configuration.md) — memory, cache, and
  checkpoint properties.
- [SELECT](../reference/sql/select.md) — query syntax and hints.
- [Indexes and tablespaces](../reference/sql/ddl.md) — creating indexes and
  changing files.
- [Data dictionary](../reference/data-dictionary.md) — `V$SQL_PLAN_CACHE`,
  `V$SYSSTAT`, `V$BUFFPOOL_STAT`.

[Back to section](README.md) · [Home](../README.md)
