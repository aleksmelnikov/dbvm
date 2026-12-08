[Back to section](README.md) · [Home](../README.md)

# Backup and restore

Practical instructions: a full and an incremental backup on a running server,
restoring the database and a single tablespace, and a cold backup. For the
theory, see
[Backup and recovery](../explanation/backup-recovery.md).

## Contents

1. [Preparation](#1-preparation)
2. [Full backup](#2-full-backup)
3. [Incremental backup](#3-incremental-backup)
4. [Restoring from a backup](#4-restoring-from-a-backup)
5. [Point-in-time recovery](#5-point-in-time-recovery)
6. [Restoring a tablespace](#6-restoring-a-tablespace)
7. [Cold backup](#7-cold-backup)
8. [Backup maintenance](#8-backup-maintenance)
9. [Limitations](#9-limitations)
10. [Related documents](#10-related-documents)

## 1. Preparation

`BACKUP`, `RESTORE`, and `RECOVER` are executed by `SYS` in `SYSDBA` mode.
Check the archiving mode:

```sql
SELECT DECODE(ARCHIVE_MODE, 0, 'NOARCHIVELOG', 1, 'ARCHIVELOG')
FROM V$ARCHIVE;
```

Online backups and recovery require `ARCHIVELOG`. The mode is switched in the
`CONTROL` phase:

```sql
SHUTDOWN IMMEDIATE;
STARTUP CONTROL;
ALTER DATABASE ARCHIVELOG;
STARTUP SERVICE;
```

Create a backup directory outside the data directory. The directory must be
accessible to the server process and have free space at least equal to the size
of the copied files:

```bash
mkdir -p /backup/dbvm
```

> **Warning:** archived logs consume space independently of backups. Monitor
> free space in `ARCHIVE_DIR` and in the backup directory.

## 2. Full backup

A full database backup is taken on a running server:

```sql
ALTER DATABASE BACKUP DATABASE TO '/backup/dbvm/full_01';
```

`BACKUP DATABASE` copies data files, checkpoint images of memory tablespaces,
and the log anchor. Current redo logs are not included. The operation itself
ends with a forced log switch, which fixes the backup boundary in the archive.

A single tablespace backup:

```sql
ALTER DATABASE BACKUP TABLESPACE app_data TO '/backup/dbvm/app_data_01';
```

`BACKUP TABLESPACE` accepts one name. Run separate statements for several
tablespaces.

Verify that the directory has been populated:

```bash
ls -l /backup/dbvm/full_01
```

The directory must contain data files, checkpoint images of memory tablespaces,
and the `loganchor0`, `loganchor1`, `loganchor2` files.

## 3. Incremental backup

An incremental backup requires `ARCHIVELOG`, enabled change tracking, and a
directory for backup files:

```sql
ALTER DATABASE ENABLE INCREMENTAL CHUNK CHANGE TRACKING;
ALTER DATABASE CHANGE BACKUP DIRECTORY '/backup/dbvm/incr';
```

Create a base level and the next level 1 backup:

```sql
ALTER DATABASE BACKUP INCREMENTAL LEVEL 0 DATABASE
    WITH TAG 'weekly';

ALTER DATABASE BACKUP INCREMENTAL LEVEL 1 DATABASE
    WITH TAG 'daily';
```

Level 1 copies pages changed since the previous incremental level. The
`LEVEL 1 CUMULATIVE` form copies changes since the last level 0. The `WITH TAG`
tag allows selecting the backup during restore.

Check the backup chain:

```sql
SELECT BACKUP_LEVEL, BACKUP_TYPE, TABLESPACE_ID,
       BACKUP_TAG, BACKUP_FILE
FROM V$BACKUP_INFO
ORDER BY BEGIN_BACKUP_TIME;
```

Level 1 cannot be created without a preceding level 0. The `backupinfo` and
`changeTracking` service files are stored in the data directory
(`$ALTIBASE_HOME/dbs`), while the directory from `CHANGE BACKUP DIRECTORY`
holds the backup files. Restore needs both the backup file chain and the
`backupinfo` file. Disabling tracking removes only `changeTracking`; the chain
history is removed by `REMOVE BACKUP INFO FILE`.

## 4. Restoring from a backup

Restore is performed in the `CONTROL` phase. For an incremental chain recorded
in `backupinfo`, stop the server, switch to `CONTROL`, restore the files, and
apply the logs:

```sql
SHUTDOWN IMMEDIATE;
STARTUP CONTROL;

ALTER DATABASE RESTORE DATABASE;
ALTER DATABASE RECOVER DATABASE;

STARTUP SERVICE;
```

`RESTORE DATABASE` restores files only from the chain recorded in `backupinfo`
(level 0 and level 1 backups). A full backup made with `BACKUP DATABASE TO '...'`
is not registered in `backupinfo`, so `RESTORE DATABASE` cannot restore it.
Such files are returned manually before startup: stop the server, place the
files from the backup directory into the corresponding `MEM_DB_DIR`,
`DEFAULT_DISK_DB_DIR`, and `LOGANCHOR_DIR` directories, then run
`ALTER DATABASE RECOVER DATABASE` in the `CONTROL` phase and `STARTUP SERVICE`.

`RECOVER DATABASE` applies archived and available online logs to the restored
files. `RESTORE DATABASE` and `RECOVER DATABASE` require `ARCHIVELOG`; on
failure the server does not move to `SERVICE`, and the cause is written to the
startup log. After the cause is fixed, the commands can be retried.

After `STARTUP SERVICE`, verify the database:

```sql
SELECT DB_NAME, DB_SIGNATURE FROM V$DATABASE;
SELECT COUNT(*) FROM app.items;
```

If a data file has been renamed or moved, the path is corrected in the
`CONTROL` phase with `ALTER DATABASE RENAME DATAFILE 'old_path' TO 'new_path'`.
A lost file is recreated with
`ALTER DATABASE CREATE DATAFILE 'old_path' [AS 'new_path']` when the log anchor
is available.

## 5. Point-in-time recovery

Incomplete recovery limits the set of backups and applied logs to a specified
point in time:

```sql
SHUTDOWN IMMEDIATE;
STARTUP CONTROL;

ALTER DATABASE RESTORE DATABASE
    UNTIL TIME '2026-11-29:12:00:00';

ALTER DATABASE RECOVER DATABASE
    UNTIL TIME '2026-11-29:12:00:00';

STARTUP SERVICE;
```

The time is specified as `YYYY-MM-DD:HH:MI:SS`. Restoring by tag selects a
backup created with `WITH TAG`:

```sql
ALTER DATABASE RESTORE DATABASE FROM TAG 'weekly';
ALTER DATABASE RECOVER DATABASE;
```

If some logs are no longer needed after incomplete recovery,
`ALTER DATABASE mydb META RESETLOGS` is executed in the `CONTROL` phase. The
command removes the unnecessary logs; before running it, make sure the database
has been restored to the required point.

## 6. Restoring a tablespace

A lost or damaged tablespace is restored separately:

```sql
SHUTDOWN IMMEDIATE;
STARTUP CONTROL;

ALTER DATABASE RESTORE TABLESPACE app_data;
ALTER DATABASE RECOVER DATABASE;

STARTUP SERVICE;
```

`RESTORE TABLESPACE` copies files of the specified tablespaces only, while
`RECOVER DATABASE` applies logs to the whole database. If a file is lost but
the log anchor is available, it can be recreated with
`ALTER DATABASE CREATE DATAFILE 'old_path' [AS 'new_path']` and then recovered
with logs. A lost checkpoint image of a memory tablespace is created with
`ALTER DATABASE CREATE CHECKPOINT IMAGE 'image_name'`.

## 7. Cold backup

A cold backup is taken only after a clean shutdown. It does not require
`ARCHIVELOG`, but it cannot restore changes made after the backup.

```bash
server stop
mkdir -p /backup/dbvm
tar -czf /backup/dbvm/cold_$(date +%Y%m%d).tar.gz \
    -C "$ALTIBASE_HOME" dbs logs conf/altibase.properties
server start
```

The archive contains data, logs, the log anchor, and the configuration file.
When archiving is used, add the `ARCHIVE_DIR` directory to the archive.

Restoring a cold backup:

```bash
server stop
mv "$ALTIBASE_HOME/dbs"  "$ALTIBASE_HOME/dbs.old"
mv "$ALTIBASE_HOME/logs" "$ALTIBASE_HOME/logs.old"
tar -xzf /backup/dbvm/cold_YYYYMMDD.tar.gz -C "$ALTIBASE_HOME"
server start
```

The old directories are kept until the startup and data verification succeed.
Copying the directories while the server is running is not a cold backup: data
files and logs are being modified at that moment.

## 8. Backup maintenance

State of incremental backups:

```sql
SELECT BACKUP_LEVEL, BACKUP_TARGET, BACKUP_TAG,
       BEGIN_BACKUP_TIME, END_BACKUP_TIME
FROM V$BACKUP_INFO;
```

Backups that are no longer needed for recovery:

```sql
SELECT * FROM V$OBSOLETE_BACKUP_INFO;
ALTER DATABASE DELETE OBSOLETE BACKUP FILES;
```

Moving existing backup files:

```sql
ALTER DATABASE MOVE BACKUP FILE TO '/backup/dbvm/archive' WITH CONTENTS;
```

Removing the incremental backup history:

```sql
ALTER DATABASE REMOVE BACKUP INFO FILE;
```

`REMOVE BACKUP INFO FILE` is executed only in the `PROCESS` phase or below and
deletes the information used to restore the chain. After that, incremental
recovery is impossible; use the command only when starting a new backup chain.

## 9. Limitations

- `BACKUP`, `RESTORE`, and `RECOVER` require `ARCHIVELOG`; in `NOARCHIVELOG`
  only a cold backup after shutdown is available.
- `RESTORE` and `RECOVER` run in the `CONTROL` phase, while `BACKUP` runs on a
  running server in the `META` phase or above.
- A full backup does not contain current redo logs. Recovery to a point after
  the backup requires archived and available online logs.
- An incremental chain requires level 0, enabled change tracking, and an intact
  backup info file.
- Volatile tablespaces are not backed up and are cleared on restart.
- A backup taken on a running server requires redo and is not an instant
  snapshot of the database.
- A backup is proven usable only by a test restore on a separate stand.

## 10. Related documents

- [Backup and recovery](../explanation/backup-recovery.md) — log, checkpoints,
  and recovery types.
- [Database startup and shutdown](../explanation/startup-shutdown.md) — phases
  and restart recovery.
- [Altering a database](../reference/sql/ddl.md#12-altering-a-database) —
  `BACKUP`, `RESTORE`, and `RECOVER` syntax.
- [Data dictionary](../reference/data-dictionary.md) — `V$BACKUP_INFO`,
  `V$OBSOLETE_BACKUP_INFO`, `V$ARCHIVE`.
- [Configuration](../reference/configuration.md) — `ARCHIVE_DIR`, `LOG_DIR`,
  `MEM_DB_DIR`.
- [dumpbi](../reference/utilities/dumpbi.md) — inspecting the backup info file.

[Back to section](README.md) · [Home](../README.md)
