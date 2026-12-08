[Back to section](README.md) · [Home](../README.md)

# Backup and recovery

Backup preserves the database state at a chosen point, while recovery returns
the database to a consistent state after a failure, file loss, or error. DBVM
relies on three mechanisms: the redo log, checkpoints, and file backups.

It is important to distinguish:

- **restore** — copying files from a backup into place;
- **recover** — applying redo logs to the restored files;
- **restart recovery** — automatic recovery after a failure without restoring
  from a backup.

## Contents

- [1. What backup protects](#1-what-backup-protects)
- [2. Log and checkpoints](#2-log-and-checkpoints)
- [3. Archive mode](#3-archive-mode)
- [4. Full backup](#4-full-backup)
- [5. Incremental backup](#5-incremental-backup)
- [6. Tablespace backup](#6-tablespace-backup)
- [7. Log anchor backup](#7-log-anchor-backup)
- [8. Restoring files](#8-restoring-files)
- [9. Applying logs](#9-applying-logs)
- [10. Restart and media recovery](#10-restart-and-media-recovery)
- [11. Managing backup files](#11-managing-backup-files)
- [12. Monitoring](#12-monitoring)
- [13. Restrictions](#13-restrictions)
- [14. Related documents](#14-related-documents)

## 1. What backup protects

A full database backup includes:

- data files of disk tablespaces;
- checkpoint images of in-memory tablespaces;
- the log anchor with log positions and checkpoint parameters.

A full backup does not include current redo logs: recovering to a point after
its creation requires archived and available online logs. Volatile tablespaces
are not copied because they are cleared on restart.

A backup does not replace the log and does not remove the need for checkpoints.
It stores a copy of the files, while the log applies changes made after the
copy.

## 2. Log and checkpoints

The redo log records changes. A record reaches the log before the modified page
is written to disk (WAL). Therefore, after a failure, committed changes can be
replayed even if their pages were not yet written to data files.

A checkpoint fixes a consistent state and reduces recovery work. During a
checkpoint, modified pages are written to disk while the server continues to
serve transactions. Memory tables use checkpoint images; disk tables flush dirty
pages and record positions in the log anchor.

The log anchor stores:

- checkpoint LSNs;
- redo log positions;
- created and deleted log file numbers;
- server state and archive mode;
- tablespace and data file attributes.

At startup, restart recovery starts from the position stored in the log anchor.
If the current anchor is lost or damaged, its copy must be restored manually
before startup.

## 3. Archive mode

To recover to a point after a backup, the database must run in `ARCHIVELOG`
mode. In this mode, filled redo logs are copied to the archive and remain
available for recovery.

```sql
ALTER DATABASE ARCHIVELOG;
ALTER DATABASE NOARCHIVELOG;

ALTER SYSTEM ARCHIVE LOG START;
ALTER SYSTEM ARCHIVE LOG STOP;
ALTER SYSTEM SWITCH LOGFILE;
```

`ALTER DATABASE ARCHIVELOG` and `NOARCHIVELOG` run in the `CONTROL` phase.
`ALTER SYSTEM SWITCH LOGFILE` forces a log switch; a backup also ends with a log
switch.

`ALTER DATABASE BACKUP ...`, `ALTER TABLESPACE ... BEGIN/END BACKUP`, and
`ALTER DATABASE BACKUP LOGANCHOR` also require `ARCHIVELOG` mode. In
`NOARCHIVELOG` mode these operations, together with `RESTORE` and `RECOVER`, are
unavailable: no archived logs exist to apply changes made after the copy. Only a
manual cold copy taken after a clean shutdown remains possible.

## 4. Full backup

A full database backup is created with:

```sql
ALTER DATABASE BACKUP DATABASE TO '/backup/full_01';
```

A full tablespace backup:

```sql
ALTER DATABASE BACKUP TABLESPACE app_data TO '/backup/full_app_data';
ALTER DATABASE BACKUP TABLESPACE app_index TO '/backup/full_app_index';
```

During the backup, the server:

1. Initiates a checkpoint.
2. Copies checkpoint images of memory tablespaces.
3. Copies the log anchor.
4. Copies data files of disk tablespaces.
5. Switches the log to mark the backup boundary in the archive.

The operation runs on a live server. The data file copy is not an instantaneous
snapshot of the whole database: changes continue to enter the log, and
consistency is reached by applying redo during recovery.

Volatile tablespaces are skipped. The `TO` directory receives the full backup
files and the log anchor. For incremental backups, service files (backup info
file and change tracking file) are stored in the incremental backup directory
set by `ALTER DATABASE CHANGE BACKUP DIRECTORY`.

## 5. Incremental backup

An incremental backup stores only changed pages. It requires `ARCHIVELOG` mode.

```sql
ALTER DATABASE CHANGE BACKUP DIRECTORY '/backup/incr';

ALTER DATABASE BACKUP INCREMENTAL LEVEL 0 DATABASE;

ALTER DATABASE BACKUP INCREMENTAL LEVEL 1 DATABASE;

ALTER DATABASE BACKUP INCREMENTAL LEVEL 1 CUMULATIVE
    TABLESPACE app_data WITH TAG 'daily';
```

Levels:

| Level | What is copied |
|---|---|
| `LEVEL 0` | All used pages; the base for later levels. |
| `LEVEL 1` | Pages changed since the previous incremental level. |
| `LEVEL 1 CUMULATIVE` | Pages changed since the last level 0. |

Changed pages are tracked in a change tracking file. Tracking must be enabled
before an incremental backup; otherwise the operation fails. It is enabled and
disabled with:

```sql
ALTER DATABASE ENABLE INCREMENTAL CHUNK CHANGE TRACKING;
ALTER DATABASE DISABLE INCREMENTAL CHUNK CHANGE TRACKING;
```

The backup chain and its parameters are recorded in the backup info file. Level
1 cannot be created without level 0. `WITH TAG` lets a later restore select the
backup with `FROM TAG`.

## 6. Tablespace backup

To back up an individual tablespace, use `ALTER DATABASE BACKUP TABLESPACE`. It
copies the selected files and checkpoint images and finishes with a log switch.

To copy files with file-system tools, use backup mode:

```sql
ALTER TABLESPACE app_data BEGIN BACKUP;
-- copy the tablespace files
ALTER TABLESPACE app_data END BACKUP;
```

`BEGIN BACKUP` puts the files into backup mode and synchronizes their current
contents. While the mode is active, changes continue to be written to the log.
After copying, `END BACKUP` clears the mode. Recovering such a copy requires
archive logs covering the copy period.

`BEGIN BACKUP` applies to disk and memory tablespaces. Volatile tablespaces are
not copied.

## 7. Log anchor backup

The log anchor can be copied separately:

```sql
ALTER DATABASE BACKUP LOGANCHOR TO '/backup/anchor_01';
```

The copy is taken without stopping the service. The `USING BACKUP LOGANCHOR`
form is accepted by the syntax but has no effect in the current implementation;
if the current log anchor is lost or damaged, restore the copy manually before
startup:

```sql
ALTER DATABASE RECOVER DATABASE
    USING BACKUP LOGANCHOR;
```

The anchor copy does not replace a full file backup: it contains only control
state.

## 8. Restoring files

Restore runs in the `CONTROL` phase and requires `ARCHIVELOG` mode:

```sql
ALTER DATABASE RESTORE DATABASE
    [FROM TAG 'tag_name' | UNTIL TIME '2026-11-29 12:00:00'];

ALTER DATABASE RESTORE TABLESPACE app_data;
```

`RESTORE DATABASE` restores files from a full or incremental chain. `FROM TAG`
selects a backup by tag, and `UNTIL TIME` limits the set of restored backups to
the specified time. `RESTORE TABLESPACE` restores only the selected tablespaces.

Files are copied into place. If a file path has changed, use
`ALTER DATABASE RENAME DATAFILE` in the `CONTROL` phase. If a file is lost but
the log anchor is available, `CREATE DATAFILE` can restore the file from anchor
data. A lost checkpoint image of a memory tablespace is recreated with
`ALTER DATABASE CREATE CHECKPOINT IMAGE` in the `CONTROL` phase.

## 9. Applying logs

After restoring files, run `RECOVER DATABASE`:

```sql
ALTER DATABASE RECOVER DATABASE;

ALTER DATABASE RECOVER DATABASE
    UNTIL TIME '2026-11-29 12:00:00';

ALTER DATABASE RECOVER DATABASE UNTIL CANCEL;

ALTER DATABASE RECOVER DATABASE
    USING BACKUP LOGANCHOR;
```

`RECOVER DATABASE` applies archived and available online logs to the restored
files. `UNTIL TIME` performs incomplete recovery up to the specified time;
`UNTIL CANCEL` stops at the last valid record. `USING BACKUP LOGANCHOR` has no
effect on recovery.

Applying logs does not include undo. `RECOVER DATABASE` does not allow active
transactions; incomplete transactions are rolled back during restart recovery.
Recovery runs in the `CONTROL` phase.

## 10. Restart and media recovery

Restart recovery runs automatically at startup after a failure. It does not need
a backup: the server uses the log anchor, online logs, and checkpoint images,
replays committed changes, and rolls back incomplete transactions. The startup
phase sequence is described in
[Database startup and shutdown](startup-shutdown.md).

Media recovery is required when data files are lost or damaged. It has two
steps:

1. `RESTORE` copies files from a backup.
2. `RECOVER` applies logs up to a chosen point.

If only one file is lost, `RESTORE TABLESPACE` and `CREATE DATAFILE` can be used.
If the log anchor is lost, restore its copy manually before startup.

## 11. Managing backup files

For incremental backups, the server maintains a backup info file and a backup
directory:

```sql
ALTER DATABASE CHANGE BACKUP DIRECTORY '/backup/incr';
ALTER DATABASE MOVE BACKUP FILE TO '/backup/archive' WITH CONTENTS;
ALTER DATABASE DELETE OBSOLETE BACKUP FILES;
ALTER DATABASE REMOVE BACKUP INFO FILE;
```

`CHANGE BACKUP DIRECTORY` changes the directory for new incremental backups; it
requires `INCREMENTAL CHUNK CHANGE TRACKING` to be enabled and a phase no
earlier than `CONTROL`. `MOVE BACKUP FILE` moves existing files, and
`DELETE OBSOLETE BACKUP FILES` removes copies no longer needed for recovery.
`REMOVE BACKUP INFO FILE` deletes the info file and runs only in the `PROCESS`
phase or earlier; the incremental backup history is then lost, so the operation
requires care.

## 12. Monitoring

| View | What it shows |
|---|---|
| `V$BACKUP_INFO` | Completed incremental backups: time, level, type, tablespace, file, and tag. |
| `V$OBSOLETE_BACKUP_INFO` | Backups no longer required for recovery. |
| `V$ARCHIVE` | Archive mode, archive thread state, current and next log file. |
| `V$LOG` | Checkpoint positions, server state, and archive mode. |
| `V$DATAFILES` | Data files, their sizes, autoextend, and state. |

Example:

```sql
SELECT BACKUP_LEVEL, BACKUP_TYPE, TABLESPACE_ID,
       BACKUP_TAG, BACKUP_FILE
FROM V$BACKUP_INFO;

SELECT ARCHIVE_MODE, ARCHIVE_THR_RUNNING,
       CURRENT_LOGFILE, NEXTLOGFILE_TO_ARCH
FROM V$ARCHIVE;
```

## 13. Restrictions

- `RESTORE` and `RECOVER` run in the `CONTROL` phase and require `ARCHIVELOG`
  mode.
- Without archived logs, changes made after a full backup cannot be recovered.
- `BACKUP` and `BEGIN BACKUP` run on a live server, in a phase no earlier than
  `META`.
- Incremental level 1 requires a preceding level 0 backup.
- A data file copy taken on a live server requires subsequent redo apply; it is
  not an instantaneous database snapshot.
- Volatile tablespaces are not copied and are cleared on restart.
- The backup info file and change tracking file must be available for
  incremental restore.
- A backup does not replace a restore test.

## 14. Related documents

- [Architecture](architecture.md#8-log-checkpoints-and-recovery) — where the log
  and recovery fit in the server model.
- [Database startup and shutdown](startup-shutdown.md) — phases and restart
  recovery.
- [MVCC and transactions](mvcc.md) — undo and transaction rollback.
- [Data storage](storage.md) — data files, pages, and tablespaces.
- [Backup in DDL](../reference/sql/ddl.md#12-altering-a-database) — `BACKUP`,
  `RESTORE`, and `RECOVER` syntax.
- [Data dictionary](../reference/data-dictionary.md) — `V$BACKUP_INFO`,
  `V$ARCHIVE`, `V$LOG`, and `V$DATAFILES`.
- [Configuration](../reference/configuration.md) — log and archive parameters.

[Back to section](README.md) · [Home](../README.md)
