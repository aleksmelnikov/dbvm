[Back to section](README.md) · [Home](../README.md)

# Database startup and shutdown

At startup, the DBVM server goes through a fixed sequence of phases. Each phase
prepares the next stage: the process environment, storage, metadata, and finally
client service. Transitions go forward only; returning from `SERVICE` to a
previous phase requires a shutdown and a new startup.

## 1. Startup phases

| Phase | What happens | What is available |
|---|---|---|
| `PRE-PROCESS` | Properties are read, the license is checked, and memory, threads, the communication manager, the query processor, and top-level storage managers are initialized. | Service initialization only. |
| `PROCESS` | A minimal process for database creation. | `CREATE DATABASE`, `DROP DATABASE`, `ALTER SYSTEM SET`, limited access to service views (`V$`). |
| `CONTROL` | Tablespace, disk, buffer pool, log, and recovery managers are initialized. Log anchor files are opened and checked. | Media recovery commands: datafile rename and restore, tablespace `DISCARD`. |
| `META` | The database is opened and checked, restart recovery runs, background threads start, and in-memory indexes are rebuilt. | Reading service views. |
| `SERVICE` | TCP/UNIX/IPC listeners are registered, and replication, audit, jobs, and other services start. After the phase completes, the listeners begin accepting connections. | Regular sessions, DML, DDL, and replication. |

## 2. Startup sequence

### 2.1. `PRE-PROCESS`

The process prepares its environment:

- loads `altibase.properties` and checks the license;
- initializes the memory manager, memory pool, and threads;
- configures signals, timers, and the process lock file;
- initializes top-level storage managers (transactions, locks, indexes, backup
  info, and change tracking);
- initializes the communication manager, the query processor, and the
  replication and service managers;
- loads error message files and writes the product version, platform, and build
  date to `altibase_boot.log`.

### 2.2. `PROCESS`

This phase is intended for database creation. `CREATE DATABASE` is available.
After the database is created, startup moves to the next phase.

`ALTER SYSTEM SET` is available from this phase, so some properties can be
changed before the database is opened. `DROP DATABASE` is allowed only in the
`PROCESS` phase; service views (`V$`) are available to a limited extent starting
with `PRE-PROCESS`.

### 2.3. `CONTROL`

Storage subsystems are initialized:

- the tablespace manager and the dirty page manager;
- memory, in-memory, and volatile space managers;
- the disk manager and the secondary buffer;
- the buffer pool;
- recovery, log, backup, and temporary table managers.

The `CONTROL` phase performs media recovery operations:

- renaming datafiles;
- restoring a lost datafile from log anchor data (`CREATE DATAFILE`);
- renaming tablespace files;
- marking a tablespace as discarded (`DISCARD`).

These operations prepare files for recovery.

#### Log anchor files

During a normal startup, the `loganchor0`, `loganchor1`, and `loganchor2` files
from the `LOGANCHOR_DIR` directories are opened and checked in the same phase.
They are the database control files: they store the service state required for
startup and recovery.

The log anchor contains:

- the start and end checkpoint LSNs (`mBeginChkptLSN`, `mEndChkptLSN`), the disk
  redo LSN, and the restart recovery start point (`mMemEndLSN`);
- log file numbers: the last created file (`mLstCreatedLogFileNo`), and the
  first and last deleted files (`mFstDeleteFileNo`, `mLstDeleteFileNo`);
- the media recovery and log reset LSNs, server state, archive mode, Storage
  Manager version, and transaction segment entry count;
- attributes of tablespaces and datafiles, checkpoint images, checkpoint paths,
  and secondary buffer files;
- backup info and change tracking attributes, as well as the replication
  recovery LSN.

All three copies are checked at startup. The copy with a valid checksum and the
greatest `mMemEndLSN` is selected; when the LSNs are equal, the copy with the
greater update counter wins. If no copy passes the check, startup fails with
`ERR-11039` (`smERR_ABORT_InvalidLogAnchorFile`) and does not proceed to `META`.

The selected copy is loaded into memory; the files are closed after reading.
When the anchor is updated, they are reopened, written, synchronized, and
closed. An update runs when the server state, checkpoints, the set of log files,
tablespaces and data files, checkpoint images and paths, secondary buffer
files, media and replication recovery LSNs, or the archive mode change. The
server loads and checks the anchor in the
`CONTROL` phase and uses it during restart recovery in `META`.

The log anchor must be available at startup. If all three copies are lost or
corrupted, the server cannot determine the tablespace layout or the recovery
start point. The copies can be placed in different directories. To protect
against disk loss, place the directories on different storage devices; in the
supplied `altibase.properties`, all three `LOGANCHOR_DIR` entries usually point
to `?/logs`.

### 2.4. `META`

This is the main database open phase:

1. The database name and version, transaction table size, and file integrity
   are checked.
2. The set of tablespace and log files is identified.
3. Restart recovery runs: the database is prepared, in-memory tablespaces are
   loaded, redo records are reapplied, and incomplete transactions are rolled
   back using undo.
4. Background threads start: checkpoint, garbage collector and delete threads.
5. In-memory indexes are rebuilt and metadata is checked.
6. Data is cleaned up and refined.
7. The statistics thread starts.

In-memory table indexes have no ready-made on-disk representation. After rows
are loaded from the checkpoint image and redo is applied, the server builds them
again. Disk indexes are stored in files and are not rebuilt at startup. The
build runs automatically; `INDEX_REBUILD_AT_STARTUP=1` (the default) rebuilds
indexes of memory tables at startup. Indexes of system tables are always rebuilt,
regardless of the parameter. Volatile table indexes are not rebuilt from a
checkpoint image at startup: the tables are empty and their indexes are
initialized in the `SERVICE` phase.

If the previous shutdown was abnormal, a consistent state is restored in
`META`. After the phase completes, the database is ready for service; client
listeners start after the `SERVICE` phase completes.

The special forms `META RESETLOGS` and `META RESETUNDO` are used during
recovery. The first removes unneeded logs after incomplete recovery.
`META RESETUNDO` is accepted by the syntax but has no effect on startup in the
current implementation.

### 2.5. `SERVICE`

In the `SERVICE` phase:

- TCP, UNIX-domain, and IPC listeners are registered;
- replication, audit, job, XA, SNMP, and sharding managers are initialized.

After the `SERVICE` phase completes, the server starts the dispatchers, and the
listeners begin accepting connections. From that point, user sessions, DML, DDL,
and replication are available.

A successful startup ends with the following log message:

```text
--- STARTUP Process SUCCESS ---
```

## 3. Controlling phases

Startup can be stopped at any phase to perform administrative operations. iSQL
provides the commands:

```sql
STARTUP PROCESS;
STARTUP CONTROL;
STARTUP META;
STARTUP SERVICE;
```

`STARTUP` without a phase starts the server up to `SERVICE`. The
`ALTER DATABASE` statement supports the same transitions:

```sql
ALTER DATABASE mydb PROCESS;
ALTER DATABASE mydb CONTROL;
ALTER DATABASE mydb META;
ALTER DATABASE mydb SERVICE;
```

Phase transitions and `STARTUP` require the `SYSDBA` privilege.

Transitions go forward only. To repeat a previous phase, stop the server and
start it again.

If any phase fails, startup stops at the current phase. If the failure is not
caused by an invalid phase transition, the server process exits. The reason is
written to `altibase_boot.log` and `altibase_error.log`.

## 4. Shutdown modes

| Mode | Sessions | Transactions | Checkpoint | Next startup |
|---|---|---|---|---|
| `NORMAL` | Waits for clients to disconnect; new connections are not accepted | Complete or roll back when a session disconnects | Performed | Normal; no incomplete changes |
| `IMMEDIATE` | Forcibly closes connections | Rolled back by the server | Performed if all sessions end before the timeout | Normal; abnormal on timeout |
| `EXIT` (abnormal) | Not disconnected | Not rolled back | Not performed | Restart recovery |

Shutdown commands:

```sql
ALTER DATABASE mydb SHUTDOWN NORMAL;
ALTER DATABASE mydb SHUTDOWN IMMEDIATE;
ALTER DATABASE mydb SHUTDOWN EXIT;
```

Abnormal shutdown is performed with `SHUTDOWN EXIT`; internal codes and server
messages refer to it as abort.

`NORMAL` and `IMMEDIATE` are allowed only in the `SERVICE` phase; `EXIT` works
from any phase. `NORMAL` and `IMMEDIATE` are not supported over IPC, while
`EXIT` over IPC is allowed.

`NORMAL` first stops accepting new connections, then waits for all clients to
disconnect. If a client stays connected, shutdown can wait indefinitely; for
maintenance, `IMMEDIATE` is usually used.

`IMMEDIATE` marks sessions as closed, closes connections, and waits for
transactions to roll back. The wait time is set by
`SHUTDOWN_IMMEDIATE_TIMEOUT` (60 seconds by default; `0` means no limit). If the
sessions do not finish in time, the process exits abnormally, and the next
startup performs recovery.

`EXIT` terminates the process immediately, without rolling back transactions or
performing a checkpoint. Use it only when the server hangs or to simulate a
failure; restart recovery is required afterwards.

If prepared transactions exist, `NORMAL` and `IMMEDIATE` do not perform an
orderly shutdown: the server reports unfinished branches and exits. They are
processed during recovery at the next startup. Open global transactions block
shutdown: the command fails until the distributed transaction has been committed
or rolled back.

## 5. Shutdown sequence

During an orderly shutdown, the server goes through the stages in reverse
order:

1. The listener stops; the server stops accepting new connections.
2. Sessions close and incomplete transactions roll back.
3. Service threads, replication, the query processor, and the data access
   subsystem stop.
4. Storage background threads stop: checkpoint, garbage collector, and delete
   threads.
5. Dirty pages are flushed and a checkpoint is performed.
6. Log, buffer pool, disk, tablespace, memory, and lock managers close.
7. Process resources and configuration properties are released.

The log shows this as follows:

```text
TRANSITION TO PHASE : Shutdown Altibase
  ==> Shutdown Service Module
  ==> Shutdown REPL Module
  ==> Shutdown QP Module
  ==> Shutdown SM Module
...
[[[[[[ ALTIBASE SHUTDOWN - Boot ]]]]]]
```

Restart recovery in the `META` phase runs on every startup. After a clean
shutdown there are no incomplete changes; if the checkpoint and page flush did
not complete, recovery returns the database to a consistent state.

## 6. Diagnostics

Key messages in `altibase_boot.log`:

- `TRANSITION TO PHASE : ...` — the server moved to the next phase;
- `... [SUCCESS]` — a phase action completed successfully;
- `--- STARTUP Process SUCCESS ---` — startup reached `SERVICE`;
- `TRANSITION TO PHASE : Shutdown Altibase` — orderly shutdown started;
- `[[[[[[ ALTIBASE SHUTDOWN - Boot ]]]]]]` — the process terminated;
- `ERR-11039` — no log anchor copy passed the check; startup does not reach
  `META`.

Regular connections open after a successful transition to `SERVICE`. If
startup fails, the cause is written to `altibase_boot.log` and
`altibase_error.log`. After the process exits, the next startup goes through all
phases again, starting from `PRE-PROCESS`.

## 7. Related documents

- [Architecture](architecture.md) — where startup phases fit in the server
  model.
- [Data storage](storage.md) — tablespaces, pages, and files.
- [Backup and recovery](backup-recovery.md) — redo, undo, and recovery after a
  failure.

[Back to section](README.md) · [Home](../README.md)
