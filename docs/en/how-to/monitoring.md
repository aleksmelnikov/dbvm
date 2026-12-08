[Back to section](README.md) · [Home](../README.md)

# Monitoring

What to check on a running server and how: sessions and queries, locks, waits,
memory, tablespaces, and replication. The sources are `V$` system views, server
logs, and the `altiMon` utility.

## Contents

1. [General state](#1-general-state)
2. [Sessions and queries](#2-sessions-and-queries)
3. [Locks](#3-locks)
4. [Waits](#4-waits)
5. [Memory](#5-memory)
6. [Tablespaces](#6-tablespaces)
7. [Replication](#7-replication)
8. [Server logs](#8-server-logs)
9. [altiMon](#9-altimon)
10. [Regular checks](#10-regular-checks)
11. [Limitations](#11-limitations)
12. [Related documents](#12-related-documents)

## 1. General state

Startup phase and uptime:

```sql
SELECT STARTUP_PHASE, WORKING_TIME_SEC
FROM V$INSTANCE;
```

A running server is in the `SERVICE` phase. `WORKING_TIME_SEC` is the number of
seconds since startup.

Product and protocol version:

```sql
SELECT PRODUCT_VERSION, PROTOCOL_VERSION
FROM V$VERSION;
```

For readable output in isql, set the line and column width:

```sql
SET LINESIZE 200;
SET COLSIZE 60;
```

## 2. Sessions and queries

List of client sessions:

```sql
SELECT ID, DB_USERNAME, SESSION_STATE, COMM_NAME,
       CLIENT_PID, LOGIN_TIME
FROM V$SESSION
ORDER BY ID;
```

`ID` is the session identifier. It is also used for a forced close:

```sql
ALTER DATABASE mydb SESSION CLOSE 42;
```

The current query of a session:

```sql
SELECT S.ID, S.DB_USERNAME,
       ST.EXECUTE_STATE, ST.EXECUTE_TIME,
       SUBSTR(ST.QUERY, 1, 200) AS QUERY_TEXT
FROM V$SESSION S
JOIN V$STATEMENT ST ON ST.ID = S.CURRENT_STMT_ID
ORDER BY ST.EXECUTE_TIME DESC;
```

`V$STATEMENT` stores information about the last statement of each session.
`EXECUTE_TIME` is the execution time in microseconds. To find long-running
queries, sort by this column and check `QUERY_START_TIME`.

SQL texts currently in the plan cache:

```sql
SELECT SQL_TEXT_ID, SQL_TEXT, CHILD_PCO_COUNT
FROM V$SQL_PLAN_CACHE_SQLTEXT
ORDER BY SQL_TEXT_ID;
```

## 3. Locks

Waits between transactions:

```sql
SELECT W.TRANS_ID, WT.SESSION_ID AS WAITING_SID,
       W.WAIT_FOR_TRANS_ID, HT.SESSION_ID AS BLOCKING_SID
FROM V$LOCK_WAIT W
JOIN V$TRANSACTION WT ON WT.ID = W.TRANS_ID
JOIN V$TRANSACTION HT ON HT.ID = W.WAIT_FOR_TRANS_ID;
```

Statements holding or waiting for locks:

```sql
SELECT SESSION_ID, LOCK_ITEM_TYPE, IS_GRANT,
       SUBSTR(QUERY, 1, 120) AS QUERY_TEXT
FROM V$LOCK_STATEMENT
ORDER BY SESSION_ID;
```

`IS_GRANT=1` means the lock is granted; `0` means the session is waiting for
it. If the wait exceeds the allowed time, the server returns `ERR-11075`. A
long transaction can be terminated by closing its session:

```sql
ALTER DATABASE mydb SESSION CLOSE 42;
```

> **Warning:** closing a session rolls back its uncommitted transaction. Make
> sure the session really blocks the work.

## 4. Waits

Total waits since startup:

```sql
SELECT EVENT, TOTAL_WAITS, TOTAL_TIMEOUTS, TIME_WAITED
FROM V$SYSTEM_EVENT
WHERE TOTAL_WAITS > 0
ORDER BY TIME_WAITED DESC;
```

Waits of current sessions:

```sql
SELECT SID, EVENT, WAIT_CLASS, WAIT_TIME
FROM V$SESSION_WAIT
ORDER BY WAIT_TIME DESC;
```

Growth of `TIME_WAITED` for `enq: TX - row lock contention, data row` indicates
row contention; growth of `enq: TX - allocate TXSEG entry` indicates
transaction-segment entry pressure. I/O waits (`db file single page read`,
`db file single page write`) are analyzed together with `V$FILESTAT` and
`V$BUFFPOOL_STAT`.

## 5. Memory

Memory usage by category:

```sql
SELECT NAME, ALLOC_SIZE, ALLOC_COUNT, MAX_TOTAL_SIZE
FROM V$MEMSTAT
ORDER BY ALLOC_SIZE DESC;
```

`ALLOC_SIZE` is the current size, and `MAX_TOTAL_SIZE` is the maximum since
startup. Growth of `Temp_Memory` during sorts and hashing means that queries do
not fit into the allocated areas.

Free pages of memory tablespaces:

```sql
SELECT SPACE_NAME, CURRENT_SIZE,
       ALLOC_PAGE_COUNT, FREE_PAGE_COUNT
FROM V$MEM_TABLESPACES;
```

If `FREE_PAGE_COUNT` is close to zero, the memory tablespace is exhausted.
Increase its size or free data.

Buffer pool efficiency:

```sql
SELECT POOL_SIZE, PAGE_SIZE, HIT_RATIO,
       GET_PAGES, READ_PAGES
FROM V$BUFFPOOL_STAT;
```

A low `HIT_RATIO` with a high `READ_PAGES` means the working set does not fit
into the buffer pool.

## 6. Tablespaces

List of tablespaces and their state:

```sql
SELECT ID, NAME, TYPE, STATE
FROM V$TABLESPACES
ORDER BY ID;
```

Data files, current and maximum size:

```sql
SELECT NAME, SPACEID, CURRSIZE, MAXSIZE, AUTOEXTEND
FROM V$DATAFILES
ORDER BY SPACEID, ID;
```

With `AUTOEXTEND=1`, a file grows up to `MAXSIZE`; when the limit is reached,
add a file or increase `MAXSIZE`. For disk tablespaces, free space is estimated
from `CURRSIZE`, `MAXSIZE`, and file state; for memory tablespaces, use
`FREE_PAGE_COUNT` from `V$MEM_TABLESPACES`.

## 7. Replication

Sender state:

```sql
SELECT REP_NAME, STATUS, XSN, COMMIT_XSN,
       SENDER_IP, PEER_IP, NET_ERROR_FLAG
FROM V$REPSENDER;
```

Receiver state and apply error counters:

```sql
SELECT REP_NAME, APPLY_XSN,
       INSERT_FAILURE_COUNT, UPDATE_FAILURE_COUNT,
       DELETE_FAILURE_COUNT
FROM V$REPRECEIVER;
```

Growing `*_FAILURE_COUNT` counters mean apply conflicts. Their analysis and
configuration are described in
[conflict resolution](replication.md).

## 8. Server logs

The main logs are in `$ALTIBASE_HOME/trc`:

| File | Content |
|---|---|
| `altibase_boot.log` | Startup and shutdown phases, initialization messages. |
| `altibase_error.log` | Startup and runtime errors. |
| `altibase_sm.log` | Storage subsystem messages. |
| `altibase_qp.log` | Query processor messages. |
| `altibase_rp.log` | Replication and part of the conflict messages. |
| `altibase_rp_conflict.log` | Detailed apply-conflict records. |

When diagnosing a failure, start with `altibase_boot.log` and
`altibase_error.log`. Messages from the storage and query subsystems help
locate the cause when startup succeeds but an operation fails.

## 9. altiMon

`altiMon` collects server and host metrics into logs. Starting and stopping:

```bash
altimon.sh start
altimon.sh stop
```

Metrics and logs are configured in `$ALTIBASE_HOME/altiMon/conf/config.xml`.
Values are written to `$ALTIBASE_HOME/altiMon/logs`: `altimon.log`, individual
metric files, `alert.log`, and `report.html`. See the
[altiMon reference](../reference/utilities/alti-mon.md) for details.

## 10. Regular checks

A minimal set of checks:

1. `V$INSTANCE.STARTUP_PHASE` is `SERVICE`, and `WORKING_TIME_SEC` grows.
2. `V$SESSION` does not contain an unexpectedly large number of sessions.
3. `V$LOCK_WAIT` does not contain long waits.
4. `V$SYSTEM_EVENT` does not show growing lock or I/O waits.
5. `V$MEM_TABLESPACES.FREE_PAGE_COUNT` and file sizes are not approaching their
   limits.
6. `V$REPSENDER` and `V$REPRECEIVER` error counters are not growing.
7. `altibase_error.log`, `altibase_rp.log`, and `altibase_rp_conflict.log` are
   not filling with errors.

The checks can be run manually or delegated to `altiMon` and an external
monitoring system that reads its logs.

## 11. Limitations

- `V$SYSSTAT` and some counters are updated periodically; a value may lag by a
  few seconds.
- `V$STATEMENT` shows the last statement of a session, not the full history.
- `V$SESSION_WAIT` contains only connected sessions.
- `V$MEMSTAT` shows process memory, not only database memory.
- OS metrics in `altiMon` depend on PICL support; on an unsupported platform
  only database metrics are collected.

## 12. Related documents

- [Data dictionary](../reference/data-dictionary.md) — description of the `V$`
  views.
- [altiMon](../reference/utilities/alti-mon.md) — configuration and logs.
- [Performance tuning](performance-tuning.md) — analyzing bottlenecks.
- [Troubleshooting](troubleshooting.md) — diagnosing common failures.
- [Replication](replication.md) — conflicts and their resolution.
- [Configuration](../reference/configuration.md) — memory, log, and replication
  properties.

[Back to section](README.md) · [Home](../README.md)
