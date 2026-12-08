[Back to section](README.md) · [Home](../README.md)

# First backup

A physical online backup of the database: checking the log archiving mode,
enabling `archivelog`, creating a directory and running the backup with a check
of the resulting files. Restore and recovery are described in the
[how-to guide](../how-to/backup-restore.md).

The example runs with the container from the [quick start](quick-start.md).

## Contents

1. [Starting the container](#1-starting-the-container)
2. [Checking the archiving mode](#2-checking-the-archiving-mode)
3. [Enabling archivelog](#3-enabling-archivelog)
4. [Backup directory](#4-backup-directory)
5. [Online backup](#5-online-backup)
6. [Checking the backup files](#6-checking-the-backup-files)
7. [Finishing](#7-finishing)

## 1. Starting the container

Start the container with the database in the background:

```bash
docker run -d --name dbvm-backup -u altibase -e MODE=daemon registry.dbvm.com/dbvm-astralinux-2.12.46
```

Flags of the command:

- `-d` — run in the background;
- `--name dbvm-backup` — container name;
- `-u altibase` — user inside the container;
- `-e MODE=daemon` — create and start the database, then wait;
- `registry.dbvm.com/dbvm-astralinux-2.12.46` — image name.

Wait until the database is ready:

```bash
docker logs dbvm-backup | grep 'STARTUP Process SUCCESS'
```

```text
--- STARTUP Process SUCCESS ---
```

## 2. Checking the archiving mode

A backup is performed by an administrator, so we connect to the database in
SYSDBA mode and check the current mode:

```bash
docker exec -it dbvm-backup bash -lc 'source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba'
```

Flags of the command:

- `-it` — interactive mode with a terminal;
- `dbvm-backup` — container name;
- `bash -lc` — shell with the environment loaded;
- `isql`: `-u sys` — user, `-p manager` — password, `-sysdba` — SYSDBA mode.

```sql
select decode(archive_mode,0,'archivelog mode is disable',1,'archivelog mode is enable') from V$ARCHIVE;
```

```text
archivelog mode is disable
1 row selected.
```

## 3. Enabling archivelog

An online backup requires `archivelog` mode. The switch is only allowed in the
`CONTROL` phase, so we shut down the database, enter that phase, change the
mode and start the database again:

```sql
shutdown immediate;
startup control;
alter database archivelog;
startup service;
```

```text
shutdown immediate success.
TRANSITION TO PHASE : PROCESS
TRANSITION TO PHASE : CONTROL
Alter success.
...
--- STARTUP Process SUCCESS ---
Command executed successfully.
```

Check the mode again:

```sql
select decode(archive_mode,0,'archivelog mode is disable',1,'archivelog mode is enable') from V$ARCHIVE;
```

```text
archivelog mode is enable
1 row selected.
```

## 4. Backup directory

Create a directory for the backup files. The OS command is run from the isql
session with `!`:

```sql
! mkdir -p /home/altibase/backup_dir
```

Flags of the command:

- `!` — pass everything after it to the OS shell;
- `mkdir -p` — create the directory, including parent directories.

## 5. Online backup

Create a full backup and archive the current log file:

```sql
ALTER DATABASE BACKUP DATABASE TO '/home/altibase/backup_dir';
ALTER SYSTEM SWITCH LOGFILE;
```

```text
Alter success.
Alter success.
```

## 6. Checking the backup files

List the directory contents from the same session:

```sql
! ls ~/backup_dir
```

```text
SYS_TBS_MEM_DATA-0-0
SYS_TBS_MEM_DIC-0-0
loganchor0
loganchor1
loganchor2
system001.dbf
undo001.dbf
```

The data files, checkpoint images and log anchor (control files) are in the
backup directory; the current redo logs are not part of the backup.

## 7. Finishing

End the session:

```sql
exit;
```

> **Warning:** `docker rm` removes the container and all data inside it.

Stop and remove the container:

```bash
docker stop dbvm-backup
docker rm dbvm-backup
```

[Back to section](README.md) · [Home](../README.md)
