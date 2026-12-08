[Back to section](README.md) · [Home](../README.md)

# Troubleshooting

The procedure for diagnosing typical DBVM failures: startup, connection, lack of
space, locks, query errors, replication, and abnormal termination. For each case,
what to check and where to look for the cause.

## Contents

1. [General procedure](#1-general-procedure)
2. [The server does not start](#2-the-server-does-not-start)
3. [The client cannot connect](#3-the-client-cannot-connect)
4. [Lack of space](#4-lack-of-space)
5. [Locks and timeouts](#5-locks-and-timeouts)
6. [Query execution errors](#6-query-execution-errors)
7. [Replication](#7-replication)
8. [Abnormal termination](#8-abnormal-termination)
9. [Diagnostic utilities](#9-diagnostic-utilities)
10. [Limitations](#10-limitations)
11. [Related documents](#11-related-documents)

## 1. General procedure

1. Record the exact error text, code, and time.
2. Find the code in the [error reference](../reference/error-codes.md) or with
   `altierr`.
3. Check `altibase_boot.log` and `altibase_error.log`.
4. Reproduce the operation and identify what fails: startup, connection, a
   specific query, or a background task.
5. Change one setting at a time and verify the result.

Do not restart the server or delete files before the logs are saved: the cause
may disappear together with the state.

## 2. The server does not start

Symptom: the process exits, clients cannot connect, and the log has no
`--- STARTUP Process SUCCESS ---` line.

Check:

- the last lines of `$ALTIBASE_HOME/trc/altibase_boot.log` — the phase where
  startup stopped;
- `$ALTIBASE_HOME/trc/altibase_error.log` — the error text;
- free space in the data, log, and `trc` directories;
- permissions and ownership of `$ALTIBASE_HOME/dbs`, `logs`, and `trc`;
- that port `PORT_NO` is not occupied by another process;
- that the last edit of `altibase.properties` has no syntax error.

If the log contains `ERR-11039`, none of the log anchor copies passed
validation. Startup does not move to the `META` phase. Check the
`LOGANCHOR_DIR` directories and restore the newest valid copy of `loganchor0`,
`loganchor1`, `loganchor2` from a backup. Do not delete the data files: without
the log anchor, the server cannot determine their composition.

If the error appeared right after a property change, restore
`altibase.properties` from the copy and start the server again. Do not use
`server create` to repair an existing database: the command creates a new
database.

## 3. The client cannot connect

`ERR-50032` means the client did not establish a connection. Check:

1. The server is in the `SERVICE` phase:

   ```sql
   SELECT STARTUP_PHASE FROM V$INSTANCE;
   ```

2. The port in the client profile or `ALTIBASE_PORT_NO` matches the server
   `PORT_NO`.
3. No firewall blocks the port between the client and the server.
4. The connection protocol matches the configuration: `ISQL_CONNECTION=TCP`,
   `UNIX`, `IPC`, `IPCDA`, `SSL`, or `IB`.
5. For SSL, `SSL_ENABLE` is on, `SSL_PORT_NO` is used, and client certificates
   meet the requirements in the
   [SSL/TLS guide](../reference/integrations/ssl-tls.md).

`ERR-410DD` occurs at startup when `JOB_THREAD_COUNT + MAX_CLIENT` exceeds the
session identifier limit (65536). Check both parameters and reduce one of them;
`MAX_CLIENT` requires a restart.

If the server is reachable but login is rejected, check the user name, password,
and the `CASE_SENSITIVE_PASSWORD` setting. The error code distinguishes an
invalid user (`ERR-31010`) from an invalid password (`ERR-4102E`).

## 4. Lack of space

### Memory tablespaces

Free pages:

```sql
SELECT SPACE_NAME, CURRENT_SIZE,
       ALLOC_PAGE_COUNT, FREE_PAGE_COUNT
FROM V$MEM_TABLESPACES;
```

If `FREE_PAGE_COUNT` is close to zero, free data or create an additional memory
tablespace. Watch the `MEM_MAX_DB_SIZE` limit: once it is reached, no new pages
are allocated.

### Disk tablespaces

Files and growth limits:

```sql
SELECT NAME, SPACEID, CURRSIZE, MAXSIZE, AUTOEXTEND
FROM V$DATAFILES
ORDER BY SPACEID, ID;
```

If a file has reached `MAXSIZE` or automatic extension is disabled, add a file:

```sql
ALTER TABLESPACE app_data
    ADD DATAFILE '/data/app_data02.dbf' SIZE 1G
    AUTOEXTEND ON NEXT 64M MAXSIZE 8G;
```

`ERR-3144E` reports a lack of space for DDL, and `ERR-11126` reports reaching
the extent limit. For DML, lack of space may manifest as a write error and a
message in `altibase_sm.log`.

### File system and archive

Check free space with an OS command:

```bash
df -h
```

When the `ARCHIVE_DIR` directory fills up, `ARCHIVE_FULL_ACTION` controls the
behavior: archiving either waits for free space or skips a file. Free space or
move archived logs without deleting those needed for recovery. Monitor
`V$ARCHIVE.ARCHIVE_THR_RUNNING` and `V$ARCHIVE.ARCHIVE_DEST`.

## 5. Locks and timeouts

`ERR-11075` means a transaction did not wait long enough for a lock.
`ERR-11041` is returned to the transaction chosen as the deadlock victim; such a
transaction must be retried.

Find the waiting and blocking transactions:

```sql
SELECT W.TRANS_ID, WT.SESSION_ID AS WAITING_SID,
       W.WAIT_FOR_TRANS_ID, HT.SESSION_ID AS BLOCKING_SID
FROM V$LOCK_WAIT W
JOIN V$TRANSACTION WT ON WT.ID = W.TRANS_ID
JOIN V$TRANSACTION HT ON HT.ID = W.WAIT_FOR_TRANS_ID;
```

Statements holding locks:

```sql
SELECT SESSION_ID, LOCK_ITEM_TYPE, IS_GRANT,
       SUBSTR(QUERY, 1, 120) AS QUERY_TEXT
FROM V$LOCK_STATEMENT;
```

If the blocking session is stuck, close it:

```sql
ALTER DATABASE mydb SESSION CLOSE 42;
```

> **Warning:** closing a session rolls back its uncommitted transaction. Make
> sure the session is not performing needed work.

To prevent deadlocks, commit transactions in the same table access order and do
not keep a transaction open while waiting for user input.

## 6. Query execution errors

An error code from a message can be decoded with the utility:

```bash
altierr 200773
altierr -n 0x31045
altierr -w connect
```

`altierr` searches `$ALTIBASE_HOME/msg/manual.txt`. If the file is missing, use
the [error reference](../reference/error-codes.md).

Current query of a session:

```sql
SELECT S.ID, S.DB_USERNAME,
       ST.EXECUTE_STATE, ST.EXECUTE_TIME,
       SUBSTR(ST.QUERY, 1, 200) AS QUERY_TEXT
FROM V$SESSION S
JOIN V$STATEMENT ST ON ST.ID = S.CURRENT_STMT_ID;
```

`ERR-01044` means the query timeout was exceeded. Check `QUERY_TIMEOUT` and the
actual execution time; do not increase the timeout until the cause of the slow
query is known.

For syntax errors, check the query text and column types. For privilege errors,
check the user's privileges and roles.

## 7. Replication

Sender state:

```sql
SELECT REP_NAME, STATUS, NET_ERROR_FLAG,
       SENDER_IP, PEER_IP, XSN
FROM V$REPSENDER;
```

Receiver error counters:

```sql
SELECT REP_NAME, APPLY_XSN,
       INSERT_FAILURE_COUNT, UPDATE_FAILURE_COUNT,
       DELETE_FAILURE_COUNT
FROM V$REPRECEIVER;
```

Apply conflicts are written to `$ALTIBASE_HOME/trc/altibase_rp.log` and
`altibase_rp_conflict.log`.
`NET_ERROR_FLAG` indicates network problems. Check the replication port
availability, the object state, and the conflict resolution settings. The
procedure is described in [conflict resolution](replication.md).

## 8. Abnormal termination

After an abnormal termination, the server performs restart recovery from the
log anchor and logs on the next startup. Do not delete logs or data files before
a successful startup.

Check:

- the last lines of `altibase_boot.log` and `altibase_error.log`;
- `checkServer.log` if a watchdog process is used;
- trace logs with `dumptrc -x -c` — the utility translates stack addresses into
  function names;
- `dumpla` to read the log anchor;
- `dumplf` to read log files.

If the server does not start after a crash, save the `dbs`, `logs`, and `trc`
directories and restore the database from a backup according to
[backup and restore](backup-restore.md).

## 9. Diagnostic utilities

| Utility | Purpose |
|---|---|
| `altierr` | Finding an error description by code or text. |
| `dumptrc` | Reading trace logs and the call stack. |
| `dumpla` | Reading log anchor files. |
| `dumplf` | Reading log files. |
| `dumpct` | Reading the `changeTracking` file. |
| `dumpbi` | Reading the `backupinfo` file. |
| `checkServer` | Watchdog process with restart. |
| `killCheckServer` | Stopping the watchdog process. |

For syntax and options, see the
[utility reference](../reference/utilities/README.md).

## 10. Limitations

- Not every failure is accompanied by an error code; the cause may be only in
  the log.
- `altierr` works with the text `manual.txt`; without it, the search is
  unavailable.
- `dumptrc -x -c` requires the `ERROR` log to be enabled and the `-x` option.
- Error codes describe a general cause; the specific object and query must be
  determined from logs and views.
- Diagnostics do not replace a backup: save the database before risky
  operations.

## 11. Related documents

- [Error codes](../reference/error-codes.md) — descriptions and actions.
- [Monitoring](monitoring.md) — sessions, locks, and waits.
- [Performance tuning](performance-tuning.md) — slow queries.
- [Backup and restore](backup-restore.md) — recovery after a failure.
- [Replication](replication.md) — apply conflicts.
- [Database startup and shutdown](../explanation/startup-shutdown.md) — phases
  and shutdown modes.
- [Utility reference](../reference/utilities/README.md) — `altierr`, `dumptrc`,
  `dumpla`, `dumplf`.

[Back to section](README.md) · [Home](../README.md)
