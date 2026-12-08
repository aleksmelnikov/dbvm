[Back to section](README.md) · [Home](../../README.md)

# DDL

Data Definition Language statements create, change and drop schema objects. An
object belongs to a user schema: if the owner is omitted, the object is created
in the current user's schema. DDL requires system privileges (`CREATE TABLE`,
`CREATE ANY TABLE`, `ALTER ANY TABLE`, and so on) or the `SYS` user. Object names
are case-insensitive unless they are enclosed in double quotes; specify the schema
and tablespace explicitly when object placement matters.

## Contents

- [1. Databases](#1-databases)
    - [1.1. Creating a database](#11-creating-a-database)
    - [1.2. Altering a database](#12-altering-a-database)
    - [1.3. Dropping a database](#13-dropping-a-database)
- [2. Files](#2-files)
    - [2.1. File types](#21-file-types)
    - [2.2. File specification](#22-file-specification)
    - [2.3. Data files and temporary files](#23-data-files-and-temporary-files)
    - [2.4. Checkpoint images of memory tablespaces](#24-checkpoint-images-of-memory-tablespaces)
    - [2.5. Logs](#25-logs)
    - [2.6. Log anchor](#26-log-anchor)
    - [2.7. Backup files](#27-backup-files)
- [3. Tablespaces](#3-tablespaces)
    - [3.1. Creating tablespaces](#31-creating-tablespaces)
    - [3.2. Altering tablespaces](#32-altering-tablespaces)
    - [3.3. Dropping tablespaces](#33-dropping-tablespaces)
- [4. Tables](#4-tables)
    - [4.1. Creating a table](#41-creating-a-table)
    - [4.2. Column constraints](#42-column-constraints)
    - [4.3. Temporary tables](#43-temporary-tables)
    - [4.4. Partitioning](#44-partitioning)
    - [4.5. CREATE TABLE AS SELECT](#45-create-table-as-select)
    - [4.6. Storage options](#46-storage-options)
    - [4.7. Altering a table](#47-altering-a-table)
    - [4.8. Dropping, truncating and renaming a table](#48-dropping-truncating-and-renaming-a-table)
    - [4.9. CONJOIN and DISJOIN](#49-conjoin-and-disjoin)
    - [4.10. Table limits](#410-table-limits)
- [5. Indexes](#5-indexes)
- [6. Views](#6-views)
- [7. Sequences](#7-sequences)
- [8. Synonyms](#8-synonyms)
- [9. Users and roles](#9-users-and-roles)
- [10. Program objects](#10-program-objects)
    - [10.1. Triggers](#101-triggers)
    - [10.2. Procedures](#102-procedures)
    - [10.3. Functions](#103-functions)
    - [10.4. Packages](#104-packages)
    - [10.5. Libraries](#105-libraries)
    - [10.6. Jobs](#106-jobs)
    - [10.7. Queues](#107-queues)
- [11. Integration and services](#11-integration-and-services)
    - [11.1. Replication](#111-replication)
    - [11.2. Database links](#112-database-links)
    - [11.3. Directories](#113-directories)
- [12. Metadata](#12-metadata)
- [13. Open questions](#13-open-questions)

## 1. Databases

### 1.1. Creating a database

Creates a database and its system tablespaces. Only the `SYS` user in `SYSDBA`
mode can run this statement, and only in the `PROCESS` phase.

```sql
CREATE DATABASE database_name
    INITSIZE = size
    { ARCHIVELOG | NOARCHIVELOG }
    { CHARACTER SET database_charset
      NATIONAL CHARACTER SET national_charset
    | NATIONAL CHARACTER SET national_charset
      CHARACTER SET database_charset };
```

| Parameter | Required | Default | Description |
|---|---|---|---|
| `database_name` | Required | — | Name of the new database. Must match the `DB_NAME` property and be at most 40 bytes. |
| `INITSIZE = size` | Required | — | Initial database size in `K`, `M` or `G` units; without a suffix the value is interpreted in kilobytes. Zero and negative values are invalid. |
| `ARCHIVELOG` | Required choice | — | Enables archive logging; required for media recovery. |
| `NOARCHIVELOG` | Required choice | — | Disables archive logging; media recovery is not possible. |
| `CHARACTER SET database_charset` | Required | — | Database character set. Valid values depend on the server build. |
| `NATIONAL CHARACTER SET national_charset` | Required | — | National character set for `NCHAR`/`NVARCHAR` types. |

The `CHARACTER SET` and `NATIONAL CHARACTER SET` clauses are both required, and
they may appear in either order.

User tablespaces are not specified in `CREATE DATABASE`; they are created
separately after the database is started.

### 1.2. Altering a database

Changes the state, files and mode of an existing database and performs
administrative backup and recovery operations. Most forms are executed by the
`SYS` user in `SYSDBA` before the `SERVICE` phase; the exception is
`SESSION CLOSE`, which does not require `SYSDBA` mode.

#### Startup and shutdown

```sql
ALTER DATABASE database_name PROCESS;
ALTER DATABASE database_name CONTROL;
ALTER DATABASE database_name META;
ALTER DATABASE database_name META UPGRADE;
ALTER DATABASE database_name META RESETLOGS;
ALTER DATABASE database_name META RESETUNDO;
ALTER DATABASE database_name SERVICE;
ALTER DATABASE database_name DOWNGRADE;

ALTER DATABASE database_name
    SHUTDOWN { NORMAL | IMMEDIATE | EXIT };
```

| Parameter | Required | Default | Description |
|---|---|---|---|
| `database_name` | Required | — | Name of the database to change. |
| `PROCESS` | Choice | — | Moves the database to the `PROCESS` phase, where only administrative operations are available. |
| `CONTROL` | Choice | — | `CONTROL` phase: media recovery, file rename/create and tablespace drop operations. |
| `META` | Choice | — | `META` phase: metadata is loaded. |
| `META UPGRADE` | Choice | — | Upgrades metadata after recovery is complete. |
| `META RESETLOGS` | Choice | — | Deletes unnecessary logs after incomplete recovery and opens the database for further startup. |
| `META RESETUNDO` | Choice | — | Accepted by the syntax but has no effect on startup in the current implementation. |
| `SERVICE` | Choice | — | `SERVICE` phase: tables are loaded and replication and normal connections become available. |
| `DOWNGRADE` | Choice | — | Downgrades metadata to an earlier version. |
| `SHUTDOWN NORMAL` | Choice | — | Waits for all clients to disconnect and shuts down normally. |
| `SHUTDOWN IMMEDIATE` | Choice | — | Disconnects all clients forcibly and shuts down normally. |
| `SHUTDOWN EXIT` | Choice | — | Terminates the server process abruptly; recovery is required on the next startup. |

File operations on data files, checkpoint images, logs and backup files are
described in [section 2](#2-files).

#### Sessions and distributed transactions

```sql
ALTER DATABASE database_name
    SESSION CLOSE { session_id | USER user_name | ALL };

ALTER DATABASE database_name
    DTX { COMMIT | ROLLBACK } transaction_id;
```

| Parameter | Required | Default | Description |
|---|---|---|---|
| `database_name` | Required | — | Name of the database. |
| `session_id` | Required choice | — | ID of the session to terminate. The current session cannot be terminated. |
| `USER user_name` | Required choice | — | Terminates the sessions of the specified user; their transactions are rolled back. |
| `ALL` | Required choice | — | Terminates all sessions except the current one. |
| `DTX COMMIT` | Required choice | — | Commits the specified distributed transaction. |
| `DTX ROLLBACK` | Required choice | — | Rolls back the specified distributed transaction. |
| `transaction_id` | Required | — | Distributed transaction ID. |

#### Backup

```sql
ALTER DATABASE BACKUP TABLESPACE tablespace_name TO 'path';
ALTER DATABASE BACKUP DATABASE TO 'path';

ALTER DATABASE BACKUP INCREMENTAL LEVEL { 0 | 1 } [CUMULATIVE]
    { DATABASE | TABLESPACE tablespace_name [, ...] }
    [WITH TAG 'tag_name'];
```

| Parameter | Required | Default | Description |
|---|---|---|---|
| `TABLESPACE tablespace_name [, ...]` | Required choice | — | Full backup of a tablespace; `BACKUP TABLESPACE` accepts one name, so run separate statements for several tablespaces. |
| `DATABASE` | Required choice | — | Performs a full backup of all memory and disk tablespaces and log anchors. |
| `TO 'path'` | Required | — | Directory where the full backup is written. |
| `INCREMENTAL` | Required form | — | Performs an incremental backup. Requires `ARCHIVELOG` mode. |
| `LEVEL 0` | Required choice | — | Base incremental level: all used pages are copied. |
| `LEVEL 1` | Required choice | — | Copies pages changed since the previous level. |
| `CUMULATIVE` | Optional | No | Level 1 copies changes since the last level 0 instead of the last level 1. |
| `WITH TAG 'tag_name'` | Optional | No tag | Sets a tag for later `FROM TAG` recovery. |

Log anchor backup and backup file location operations are described in
sections 2.6 and 2.7.

#### Restore and recovery

```sql
ALTER DATABASE RESTORE DATABASE
    [FROM TAG 'tag_name' | UNTIL TIME 'time'];

ALTER DATABASE RESTORE TABLESPACE tablespace_name [, ...];

ALTER DATABASE RECOVER DATABASE
    [FROM TAG 'tag_name' | UNTIL TIME 'time' | UNTIL CANCEL]
    [USING BACKUP LOGANCHOR];
```

| Parameter | Required | Default | Description |
|---|---|---|---|
| `RESTORE DATABASE` | Required form | — | Restores the database from a full or incremental backup. |
| `RESTORE TABLESPACE ...` | Required form | — | Restores the listed tablespaces. |
| `FROM TAG 'tag_name'` | Optional | Latest available backup | Selects a backup by tag. |
| `UNTIL TIME 'time'` | Optional | Current point in time | Limits recovery to the specified time. |
| `RECOVER DATABASE` | Required form | — | Performs complete or incomplete recovery by applying archived logs. |
| `UNTIL CANCEL` | Optional | — | Stops log application at the last valid record. |
| `USING BACKUP LOGANCHOR` | Optional | No | Uses a backup log anchor instead of the current one. |

#### Snapshots

```sql
ALTER DATABASE BEGIN SNAPSHOT;
ALTER DATABASE END SNAPSHOT;
```

| Parameter | Required | Default | Description |
|---|---|---|---|
| `BEGIN SNAPSHOT` | Required form | — | Fixes an SCN at snapshot start for consistent data export with iLoader. |
| `END SNAPSHOT` | Required form | — | Ends the snapshot and releases its resources. |

`BEGIN/END SNAPSHOT` manages an MVCC snapshot and does not create files;
checkpoint image files of memory tablespaces are described in section 2.4.

### 1.3. Dropping a database

Drops the database, its data, logs and log anchors. Only the `SYS` user in
`SYSDBA` mode can run it, and only in the `PROCESS` phase.

```sql
DROP DATABASE database_name;
```

| Parameter | Required | Default | Description |
|---|---|---|---|
| `database_name` | Required | — | Name of the database to drop; must match the current `DB_NAME`. |

## 2. Files

The DBMS uses several file types: data files, temporary files, checkpoint
images of memory tablespaces, logs, the log anchor and backup files. Different
operators apply to different file types; some operations are performed at the
database level (`ALTER DATABASE`), some at the tablespace level
(`ALTER TABLESPACE`), and some at the system level (`ALTER SYSTEM`).

### 2.1. File types

| Type | Purpose | Management |
|---|---|---|
| `DATAFILE` | Data files of disk tablespaces. | `CREATE TABLESPACE ... DATAFILE`, `ALTER TABLESPACE ... ADD/DROP/RENAME/ALTER DATAFILE`, `ALTER DATABASE RENAME/CREATE DATAFILE`. |
| `TEMPFILE` | Temporary files of `TEMPORARY` tablespaces. | `CREATE TEMPORARY TABLESPACE ... TEMPFILE`, `ALTER TABLESPACE ... ADD/DROP/RENAME/ALTER TEMPFILE`. |
| `CHECKPOINT IMAGE` | Checkpoint images of memory tablespaces. | `CREATE MEMORY TABLESPACE ... CHECKPOINT PATH`, `ALTER TABLESPACE ... ADD/RENAME/DROP CHECKPOINT PATH`, `ALTER DATABASE CREATE CHECKPOINT IMAGE`. |
| `REDO LOG` | Transaction logs. | `ALTER SYSTEM SWITCH LOGFILE`; size and file count are set by properties. |
| `ARCHIVE LOG` | Archived logs. | `ALTER DATABASE ARCHIVELOG/NOARCHIVELOG`, `ALTER SYSTEM ARCHIVE LOG START/STOP`. |
| `LOG ANCHOR` | Service files with information about logs and data files. | `ALTER DATABASE BACKUP LOGANCHOR`; used by `RESTORE ... USING BACKUP LOGANCHOR`. |
| `BACKUP FILE` | Full and incremental backups. | `ALTER DATABASE BACKUP ...`, `CHANGE BACKUP DIRECTORY`, `MOVE BACKUP FILE`, `DELETE OBSOLETE BACKUP FILES`, `REMOVE BACKUP INFO FILE`. |
| `PASSWORD FILE` | The `syspassword` password file. | Not managed by SQL; use the `altipasswd` utility. |

“Snapshots” of memory tablespaces are checkpoint images (`CHECKPOINT IMAGE`).
`ALTER DATABASE BEGIN/END SNAPSHOT` creates an MVCC snapshot and is unrelated
to files.

### 2.2. File specification

```sql
filespec ::= 'path' [SIZE n [K | M | G]] [REUSE]
    [ AUTOEXTEND { OFF
                 | ON [NEXT n [K | M | G]]
                      [MAXSIZE { n [K | M | G] | UNLIMITED }] } ]
```

| Parameter | Required | Default | Description |
|---|---|---|---|
| `'path'` | Required | — | File path. For rename operations in the `CONTROL` phase the path must be absolute. |
| `SIZE n [K \| M \| G]` | Optional | Depends on the operation and server property | Initial file size. Without a suffix the unit is kilobytes. |
| `REUSE` | Optional | No | Allows an existing file to be reused, destroying its contents. |
| `AUTOEXTEND` | Optional | `OFF` | Enables or disables automatic file growth. |
| `NEXT n [K \| M \| G]` | Optional | `USER_DATA_FILE_NEXT_SIZE` property; for memory/volatile — `EXPAND_CHUNK_PAGE_COUNT` | Automatic growth increment. |
| `MAXSIZE n [K \| M \| G]` | Optional | `USER_DATA_FILE_MAX_SIZE` property; for memory/volatile — unlimited | Maximum file size. |
| `UNLIMITED` | Optional | Enabled for memory/volatile | Does not limit the maximum size. |

`filespec` is used in `CREATE TABLESPACE` (section 3.1) and in
`ALTER TABLESPACE ... ADD { DATAFILE | TEMPFILE }` (section 2.3).

### 2.3. Data files and temporary files

```sql
ALTER DATABASE RENAME DATAFILE 'old_path' TO 'new_path';
ALTER DATABASE CREATE DATAFILE 'old_path' [AS 'new_path'];

ALTER TABLESPACE tbs ADD { DATAFILE | TEMPFILE } filespec [, ...];
ALTER TABLESPACE tbs DROP { DATAFILE | TEMPFILE } 'path' [, ...];
ALTER TABLESPACE tbs RENAME { DATAFILE | TEMPFILE } 'old_path' [, ...]
    TO 'new_path' [, ...];
ALTER TABLESPACE tbs ALTER { DATAFILE | TEMPFILE } 'path'
    { AUTOEXTEND { ON [NEXT size] [MAXSIZE size | UNLIMITED] | OFF }
    | SIZE size };
```

| Parameter | Required | Default | Description |
|---|---|---|---|
| `ALTER DATABASE RENAME DATAFILE 'old_path' TO 'new_path'` | Required form | — | Changes the path of an existing data file. Runs in the `CONTROL` phase; both paths must be absolute. |
| `ALTER DATABASE CREATE DATAFILE 'old_path' [AS 'new_path']` | Required form | File name from `old_path` | Recreates a lost data file from log anchor data. Runs in the `CONTROL` phase. |
| `ALTER TABLESPACE ... ADD { DATAFILE \| TEMPFILE } filespec` | Required form | — | Adds one or more files to a disk or temporary tablespace. |
| `ALTER TABLESPACE ... DROP { DATAFILE \| TEMPFILE } 'path'` | Required form | — | Removes a file from the tablespace; the physical file is deleted manually. |
| `ALTER TABLESPACE ... RENAME { DATAFILE \| TEMPFILE } 'old_path' TO 'new_path'` | Required form | — | Renames or moves files; runs in the `CONTROL` phase. |
| `ALTER TABLESPACE ... ALTER ... SIZE` | Required form | — | Changes the file size. |
| `ALTER TABLESPACE ... ALTER ... AUTOEXTEND` | Required form | — | Changes automatic file growth settings. |

`CREATE DATAFILE` is not ordinary file creation, but a recovery operation
after a file loss. Ordinary creation is done with
`CREATE TABLESPACE ... DATAFILE 'path' ...` or
`ALTER TABLESPACE ... ADD DATAFILE 'path' ...`.

### 2.4. Checkpoint images of memory tablespaces

```sql
ALTER DATABASE CREATE CHECKPOINT IMAGE 'image_name';

ALTER TABLESPACE tbs ADD CHECKPOINT PATH 'path';
ALTER TABLESPACE tbs RENAME CHECKPOINT PATH 'old_path' TO 'new_path';
ALTER TABLESPACE tbs DROP CHECKPOINT PATH 'path';
```

| Parameter | Required | Default | Description |
|---|---|---|---|
| `ALTER DATABASE CREATE CHECKPOINT IMAGE 'image_name'` | Required form | — | Recreates a lost checkpoint image for a memory tablespace in its configured directory. Runs in the `CONTROL` phase. |
| `ALTER TABLESPACE ... ADD CHECKPOINT PATH 'path'` | Required form | — | Adds a checkpoint image directory; runs in the `CONTROL` phase. |
| `ALTER TABLESPACE ... RENAME CHECKPOINT PATH 'old_path' TO 'new_path'` | Required form | — | Changes a checkpoint image directory; runs in the `CONTROL` phase. |
| `ALTER TABLESPACE ... DROP CHECKPOINT PATH 'path'` | Required form | — | Removes a checkpoint image directory; at least one directory must remain. |

Checkpoint images are created for memory tablespaces. `CHECKPOINT PATH`
directories can be specified when the tablespace is created (section 3.1) and
changed with `ALTER TABLESPACE`. `ALTER DATABASE BEGIN/END SNAPSHOT` manages an
MVCC snapshot, not checkpoint image files.

### 2.5. Logs

```sql
ALTER DATABASE { ARCHIVELOG | NOARCHIVELOG };
ALTER SYSTEM SWITCH LOGFILE;
ALTER SYSTEM ARCHIVE LOG { START | STOP };
```

| Parameter | Required | Default | Description |
|---|---|---|---|
| `ALTER DATABASE ARCHIVELOG` | Required choice | — | Enables log archiving in the `CONTROL` phase. |
| `ALTER DATABASE NOARCHIVELOG` | Required choice | — | Disables log archiving in the `CONTROL` phase. |
| `ALTER SYSTEM SWITCH LOGFILE` | Required form | — | Switches the current redo log. |
| `ALTER SYSTEM ARCHIVE LOG START` | Required choice | — | Starts log archiving. |
| `ALTER SYSTEM ARCHIVE LOG STOP` | Required choice | — | Stops log archiving. |

`ALTER SYSTEM` is not DDL in the narrow sense, but these statements manage logs
and are therefore included here. Redo log size and file count are set by server
properties.

### 2.6. Log anchor

```sql
ALTER DATABASE BACKUP LOGANCHOR TO 'path';
```

| Parameter | Required | Default | Description |
|---|---|---|---|
| `ALTER DATABASE BACKUP LOGANCHOR TO 'path'` | Required form | — | Makes a full copy of log anchor files without stopping the service. |

The log anchor copy is used by `RESTORE ... USING BACKUP LOGANCHOR`
(section 1.2).

### 2.7. Backup files

```sql
ALTER DATABASE CHANGE BACKUP DIRECTORY 'path';
ALTER DATABASE MOVE BACKUP FILE TO 'path' [WITH CONTENTS];
ALTER DATABASE DELETE OBSOLETE BACKUP FILES;
ALTER DATABASE REMOVE BACKUP INFO FILE;
ALTER DATABASE { ENABLE | DISABLE } INCREMENTAL CHUNK CHANGE TRACKING;
```

| Parameter | Required | Default | Description |
|---|---|---|---|
| `CHANGE BACKUP DIRECTORY 'path'` | Required form | — | Changes the directory for incremental backups. |
| `MOVE BACKUP FILE TO 'path'` | Required form | — | Moves backup files to a new directory. |
| `WITH CONTENTS` | Optional | No | Copies existing backup files during the move. |
| `DELETE OBSOLETE BACKUP FILES` | Required form | — | Deletes obsolete incremental backup files. |
| `REMOVE BACKUP INFO FILE` | Required form | — | Deletes the backup information file. |
| `ENABLE INCREMENTAL CHUNK CHANGE TRACKING` | Required choice | Disabled | Enables changed-page tracking for incremental backups. |
| `DISABLE INCREMENTAL CHUNK CHANGE TRACKING` | Required choice | — | Disables changed-page tracking. |

Creating full and incremental backups (`ALTER DATABASE BACKUP ...`) and
restoring (`RESTORE`/`RECOVER`) are described in section 1.2; this section
covers backup file location operations.

## 3. Tablespaces

A tablespace groups files or memory areas that hold object segments.

### 3.1. Creating tablespaces

```sql
CREATE [DISK [DATA]] TABLESPACE tbs
    DATAFILE filespec [, ...]
    [ EXTENTSIZE n [K | M | G] ]
    [ SEGMENT MANAGEMENT { AUTO | MANUAL } ]
    [ { COMPRESSED | UNCOMPRESSED } LOGGING ];

CREATE MEMORY [DATA] TABLESPACE tbs
    SIZE n [K | M | G]
    [ AUTOEXTEND { OFF
                 | ON [NEXT n [K | M | G]]
                      [MAXSIZE { n [K | M | G] | UNLIMITED }] } ]
    [ CHECKPOINT PATH 'path' [, 'path' ...] ]
    [ SPLIT EACH n [K | M | G] ]
    [ { ONLINE | OFFLINE } ]
    [ { COMPRESSED | UNCOMPRESSED } LOGGING ];

CREATE VOLATILE [DATA] TABLESPACE tbs
    SIZE n [K | M | G]
    [ AUTOEXTEND { OFF
                 | ON [NEXT n [K | M | G]]
                      [MAXSIZE { n [K | M | G] | UNLIMITED }] } ]
    [ { COMPRESSED | UNCOMPRESSED } LOGGING ];

CREATE TEMPORARY TABLESPACE tbs
    TEMPFILE filespec [, ...]
    [ EXTENTSIZE n [K | M | G] ]
    [ SEGMENT MANAGEMENT { AUTO | MANUAL } ]
    [ { COMPRESSED | UNCOMPRESSED } LOGGING ];
```


| Parameter | Required | Default | Description |
|---|---|---|---|
| `DISK` | Optional | Disk tablespace | Creates a disk tablespace. |
| `MEMORY` | Optional choice | — | Creates a memory tablespace for memory tables. |
| `VOLATILE` | Optional choice | — | Creates a volatile tablespace for temporary tables; cleared on restart. |
| `TEMPORARY` | Optional choice | — | Creates a temporary tablespace for intermediate query results. |
| `DATA` | Optional | Data tablespace | Refines the tablespace purpose; `DATA` is the default type. |
| `tablespace_name` | Required | — | Name of the new tablespace. |
| `DATAFILE filespec` | Required for `DISK` | — | Data file; the `filespec` syntax is in section 2.2. |
| `TEMPFILE filespec` | Required for `TEMPORARY` | — | Temporary file; the `filespec` syntax is in section 2.2. |
| `SIZE size` | Required for `MEMORY`/`VOLATILE` | For `DISK`, `USER_DATA_FILE_INIT_SIZE`, usually 100M | Initial file or tablespace size. Units: `K`, `M`, `G`; no suffix means kilobytes. |
| `REUSE` | Optional | No | Reuses an existing file, destroying its contents. |
| `AUTOEXTEND` | Optional | `OFF` | Controls automatic size growth. |
| `NEXT size` | Optional | `USER_DATA_FILE_NEXT_SIZE`; for memory/volatile, `EXPAND_CHUNK_PAGE_COUNT` | Automatic growth increment. |
| `MAXSIZE size` | Optional | For `DISK`, `USER_DATA_FILE_MAX_SIZE`; for memory/volatile, `UNLIMITED` | Maximum file or tablespace size. |
| `UNLIMITED` | Optional | Enabled for memory/volatile | Removes the maximum size limit. |
| `EXTENTSIZE size` | Optional | `8 * PAGESIZE` (64 KB with an 8 KB page) | Extent size; must be at least `2 * PAGESIZE`, otherwise `ERR-31200`. |
| `SEGMENT MANAGEMENT` | Optional | `AUTO` (`DEFAULT_SEGMENT_MANAGEMENT_TYPE`) | Segment management: `AUTO` (bitmap) or `MANUAL` (free list). |
| `CHECKPOINT PATH 'path'` | Optional | `MEM_DB_DIR` | Checkpoint image directory for a memory tablespace; multiple paths are allowed. |
| `SPLIT EACH size` | Optional | `DEFAULT_MEM_DB_FILE_SIZE` | Split size for a checkpoint image file. |
| `ONLINE` / `OFFLINE` | Optional | `ONLINE` | Initial state of a memory tablespace. |
| `COMPRESSED LOGGING` / `UNCOMPRESSED LOGGING` | Optional | `UNCOMPRESSED LOGGING` | Enables or disables log compression for the tablespace. |

`DISK` and `DATA` can be omitted: a disk data tablespace is created by default.
A disk tablespace consists of data files; `REUSE` allows an existing file to be
reused, destroying its contents. `AUTOEXTEND`, `NEXT` and `MAXSIZE` control
automatic growth.

A memory tablespace stores tables in memory and saves checkpoint images to
disk. `CHECKPOINT PATH` sets the directories for those images, and `SPLIT EACH`
sets the size of a split file. A volatile tablespace is used for temporary
tables and is cleared when the server restarts. A temporary tablespace stores
intermediate query results in disk files.

### 3.2. Altering tablespaces

`ALTER TABLESPACE` changes attributes and the state of a tablespace:

```sql
ALTER TABLESPACE tbs
    ALTER AUTOEXTEND { ON [NEXT size] [MAXSIZE size | UNLIMITED] | OFF };

ALTER TABLESPACE tbs { ONLINE | OFFLINE };
ALTER TABLESPACE tbs { COMPRESSED | UNCOMPRESSED } LOGGING;
ALTER TABLESPACE tbs RENAME TO new_tbs;

ALTER TABLESPACE tbs { BEGIN | END } BACKUP;
ALTER TABLESPACE tbs DISCARD;
```

| Operation | Required | Default | Description |
|---|---|---|---|
| `tablespace_name` | Required | — | Name of the tablespace to change. |
| `ALTER AUTOEXTEND` | Optional operation | — | Without a file name, changes automatic growth for the whole memory or volatile tablespace; for a disk file, use `ALTER DATAFILE 'path' AUTOEXTEND` (section 2.3). |
| `ONLINE` | Optional operation | — | Brings the tablespace online. |
| `OFFLINE` | Optional operation | — | Takes the tablespace offline; its objects become unavailable. |
| `COMPRESSED LOGGING` / `UNCOMPRESSED LOGGING` | Optional operation | `UNCOMPRESSED LOGGING` | Enables or disables log compression for the tablespace. |
| `RENAME TO` | Optional operation | — | Renames the tablespace. |
| `DISCARD` | Optional operation | — | Marks the tablespace discarded in the `CONTROL` phase; it cannot return online. |
| `BEGIN BACKUP` | Optional operation | — | Starts an online backup of the tablespace. |
| `END BACKUP` | Optional operation | — | Finishes an online backup of the tablespace. |

Memory and volatile tablespaces do not support every operation: `BEGIN BACKUP`
applies to disk and memory tablespaces, but not to volatile ones. `ALTER
AUTOEXTEND` without a file name changes automatic growth for the entire memory
or volatile tablespace.
Data and temporary file operations are described in section 2.3; checkpoint
image directories in section 2.4.

### 3.3. Dropping tablespaces

```sql
DROP TABLESPACE tbs
    [INCLUDING CONTENTS [AND DATAFILES]]
    [CASCADE CONSTRAINTS];
```


| Parameter | Required | Default | Description |
|---|---|---|---|
| `tablespace_name` | Required | — | Name of the tablespace to drop. |
| `INCLUDING CONTENTS` | Required if the tablespace is not empty | No | Allows dropping the tablespace with its objects. |
| `AND DATAFILES` | Optional | No | Removes data files; does not apply to volatile tablespaces. |
| `CASCADE CONSTRAINTS` | Optional | No | Drops foreign keys that reference tables in the tablespace. |

If the tablespace contains objects, `INCLUDING CONTENTS` is required.
`AND DATAFILES` also removes the files but does not apply to volatile
tablespaces. `CASCADE CONSTRAINTS` drops foreign keys in other tablespaces that
reference tables in the tablespace being dropped. The system tablespaces
`SYS_TBS_MEM_DIC`, `SYS_TBS_MEM_DATA`, `SYS_TBS_DISK_DATA`,
`SYS_TBS_DISK_UNDO` and `SYS_TBS_DISK_TEMP` cannot be dropped.

## 4. Tables

### 4.1. Creating a table

Statement syntax:

```sql
CREATE [GLOBAL TEMPORARY] TABLE [schema.]table
(
    { column_definition | table_constraint } [, ...]
)
[ ON COMMIT { DELETE | PRESERVE } ROWS ]
[ PARTITION BY { RANGE | HASH | LIST | RANGE_USING_HASH }
    ( column [, ...] ) ( PARTITION part [, ...] ) ]
[ { ENABLE | DISABLE } ROW MOVEMENT ]
[ MAXROWS n ]
[ ACCESS { READ ONLY | READ WRITE | READ APPEND } ]
[ TABLESPACE tbs ]
[ PCTFREE n ] [ PCTUSED n ]
[ INITRANS n ] [ MAXTRANS n ]
[ STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n ) ]
[ { COMPRESSED | UNCOMPRESSED } LOGGING ]
[ { LOGGING | NOLOGGING } ]
[ PARALLEL n | NOPARALLEL ]
[ COMPRESS ( column [, ...] ) ]
[ LOB ( column [, ...] ) STORE AS
    ( { TABLESPACE tbs | LOGGING | NOLOGGING | BUFFER | NOBUFFER }
      [, ...] ) ];

column_definition ::=
    column data_type
    [ FIXED | VARIABLE | VARIABLE LARGE ]
    [ IN ROW n ]
    [ DEFAULT expression ]
    [ column_constraint ... ];

column_constraint ::=
    [ CONSTRAINT name ]
    { NULL
    | NOT NULL
    | CHECK ( condition )
    | { UNIQUE | LOCALUNIQUE | PRIMARY KEY }
        [ ASC | DESC ]
        [ DIRECTKEY [ MAXSIZE n ] ]
        [ SET PERSISTENT = { ON | OFF } ]
        [ USING INDEX
            [ LOCAL [ ( PARTITION index_partition ON table_partition
                       [ TABLESPACE tbs ] [, ...] ) ] ]
            [ TABLESPACE tbs | PARALLEL n | NOPARALLEL
            | LOGGING | NOLOGGING [ FORCE | NOFORCE ] ]
            [ INITRANS n ] [ MAXTRANS n ] ]
    | references_specification
        [ ENABLE ] [ VALIDATE | NOVALIDATE ] };

table_constraint ::=
    [ CONSTRAINT name ]
    { { UNIQUE | LOCALUNIQUE | PRIMARY KEY }
        ( column [ ASC | DESC ] [, ...] )
        [ DIRECTKEY [ MAXSIZE n ] ]
        [ SET PERSISTENT = { ON | OFF } ]
        [ USING INDEX
            [ LOCAL [ ( PARTITION index_partition ON table_partition
                       [ TABLESPACE tbs ] [, ...] ) ] ]
            [ TABLESPACE tbs | PARALLEL n | NOPARALLEL
            | LOGGING | NOLOGGING [ FORCE | NOFORCE ] ]
            [ INITRANS n ] [ MAXTRANS n ] ]
    | FOREIGN KEY ( column [, ...] ) references_specification
        [ ENABLE ] [ VALIDATE | NOVALIDATE ]
    | CHECK ( condition ) };

references_specification ::=
    REFERENCES [schema.]table [ ( column [, ...] ) ]
    [ ON INSERT NO ACTION ]
    [ ON UPDATE NO ACTION ]
    [ ON DELETE { NO ACTION | CASCADE | SET NULL } ];

lob_storage_attribute ::=
    TABLESPACE tbs | LOGGING | NOLOGGING | BUFFER | NOBUFFER;
```


| Parameter | Required | Default | Description |
|---|---|---|---|
| `[GLOBAL] TEMPORARY` | Optional | Regular table | Creates a temporary table; `GLOBAL` does not change behavior. |
| `[schema.]table` | Required | Current user schema | Table name. |
| `column_definition` | Required | — | Column name, type and optional attributes (`FIXED`/`VARIABLE`, `IN ROW`, `DEFAULT`, constraints). |
| `DEFAULT expression` | Optional | `NULL` | Initial value; an explicit `DEFAULT` is not allowed for `TIMESTAMP`. |
| `column_constraint` | Optional | `NULL` allowed | Column constraint: `NULL`/`NOT NULL`, `UNIQUE`, `LOCALUNIQUE`, `PRIMARY KEY`, `CHECK`, `REFERENCES`. |
| `table_constraint` | Optional | — | Multi-column constraint: `UNIQUE`, `LOCALUNIQUE`, `PRIMARY KEY`, `FOREIGN KEY`, `CHECK`. |
| `ON COMMIT { DELETE \| PRESERVE } ROWS` | Optional; temporary tables only | `DELETE ROWS` | Deletes data on `COMMIT`/`ROLLBACK` or keeps it until session end. |
| `TABLESPACE tablespace` | Optional | User's `DEFAULT TABLESPACE` | Table tablespace. |
| `MAXROWS n` | Optional | Unlimited | Maximum number of rows; incompatible with partitioning. |
| `{ ENABLE \| DISABLE } ROW MOVEMENT` | Optional | `DISABLE` | Allows or forbids moving a row between partitions. |
| `{ LOGGING \| NOLOGGING }` | Optional | `LOGGING` | Controls logging of table changes. |
| `{ COMPRESSED \| UNCOMPRESSED } LOGGING` | Optional | `UNCOMPRESSED LOGGING` | Log compression for the table. |
| `COMPRESS (column [, ...])` | Optional | No compression | Compresses the listed columns; PK/UNIQUE and `TIMESTAMP` cannot be compressed. |
| `ACCESS ...` | Optional | `READ WRITE` | Access mode: `READ ONLY`, `READ WRITE` or `READ APPEND`. |
| `PARALLEL n` / `NOPARALLEL` | Optional | `NOPARALLEL` | Number of parallel execution threads. |
| `LOB (...) STORE AS ( lob_storage_attribute [, ...] )` | Optional | Table tablespace | Separate LOB storage for a disk table; attributes are `TABLESPACE`, `LOGGING`/`NOLOGGING`, `BUFFER`/`NOBUFFER`. |
| `STORAGE (INITEXTENTS ..., NEXTEXTENTS ..., MINEXTENTS ..., MAXEXTENTS ...)` | Optional | `1`, `1`, `1`, no limit | Segment extent parameters. |
| `PCTFREE` | Optional | `10` | Percentage of page space reserved for updates. |
| `PCTUSED` | Optional | `40` | Page fill threshold at which inserts resume. |
| `INITRANS` | Optional | `2` | Initial transaction slot count. |
| `MAXTRANS` | Optional | `120` | Maximum transaction slot count. |

Only the table name and the column list with types are mandatory. Optional
clauses have a fixed order: `ON COMMIT`, partitioning, table attributes,
`STORAGE`, logging, parallelism, column compression, and finally
`LOB ... STORE AS`. The order of elements inside `STORAGE`, `LOB` and
`USING INDEX` is also fixed by the grammar, and the same clause cannot be
repeated.

The storage type of a table is determined by its tablespace: a disk tablespace
creates a disk table, and a memory tablespace creates a memory table.
`CREATE TABLE` has no separate `MEMORY` keyword.

### 4.2. Column constraints

Each column has a name, a type and optional constraints. Types and their valid
ranges are listed in [Data types](data-types.md).

| Constraint | Meaning |
|---|---|
| `NOT NULL` | The value `NULL` is not allowed. |
| `NULL` | The value `NULL` is allowed; this is the default behavior. |
| `UNIQUE` | Values are unique; `NULL` is allowed. |
| `PRIMARY KEY` | A unique, non-null key; at most one per table. |
| `CHECK (condition)` | The value must satisfy the condition. |
| `REFERENCES table [(column)]` | A foreign key to another table's primary or unique key. |

A constraint can have a name: `CONSTRAINT name ...`. Foreign keys support
`ON INSERT NO ACTION`, `ON UPDATE NO ACTION`, `ON DELETE NO ACTION`,
`ON DELETE CASCADE` and `ON DELETE SET NULL`. With `SET NULL`, the foreign-key
column must allow `NULL`. A constraint can be created enabled (`ENABLE`) and
existing rows can be checked (`VALIDATE`) or left unchecked (`NOVALIDATE`).

`PRIMARY KEY`, `UNIQUE` and `LOCALUNIQUE` can be defined for a column or for a
set of columns. A key can contain up to 32 columns. For `UNIQUE` and foreign
keys, the number and types of columns must match the referenced key.

A sequence's `NEXTVAL` may be used in `DEFAULT`; the value is generated on
insert. Subqueries, sequences, pseudo columns
(`LEVEL`, `ROWNUM`), non-deterministic functions (`SYSDATE`, `USER_ID`) and LOB
values cannot be used in `CHECK`.

If `DEFAULT` is not specified, the initial value is `NULL`. The exception is
`TIMESTAMP`: the server generates that value, and an explicit `DEFAULT` is not
allowed.

### 4.3. Temporary tables

A temporary table is created with `CREATE [GLOBAL] TEMPORARY TABLE`. Its
definition is stored in the dictionary, but its data is visible only within a
session or transaction:

- `ON COMMIT DELETE ROWS` removes the data on `COMMIT` or `ROLLBACK`; this is
  the default.
- `ON COMMIT PRESERVE ROWS` keeps the data until the session ends.

Temporary tables can only be placed in a volatile tablespace. They cannot be
partitioned, cannot have foreign keys, and do not support distributed
transactions.

### 4.4. Partitioning

Partitioning is specified after the table column and constraint list, but before
the remaining table options (`ENABLE ROW MOVEMENT`, `TABLESPACE`, and so on).
The complete syntax for range partitioning is:

```sql
CREATE TABLE [schema.]table
(
    column type [constraint],
    ...
)
PARTITION BY RANGE (column [, ...])
(
    PARTITION p1 VALUES LESS THAN (value [, ...])
        [TABLESPACE tbs]
        [LOB (lob_column [, ...]) STORE AS
            ( { TABLESPACE lob_tbs | LOGGING | NOLOGGING
              | BUFFER | NOBUFFER } [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND }],
    PARTITION p2 VALUES LESS THAN (value [, ...])
        [TABLESPACE tbs]
        [LOB (lob_column [, ...]) STORE AS
            ( { TABLESPACE lob_tbs | LOGGING | NOLOGGING
              | BUFFER | NOBUFFER } [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND }],
    PARTITION pdefault VALUES DEFAULT
        [TABLESPACE tbs]
        [LOB (lob_column [, ...]) STORE AS
            ( { TABLESPACE lob_tbs | LOGGING | NOLOGGING
              | BUFFER | NOBUFFER } [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND }]
)
[ENABLE ROW MOVEMENT]
[TABLESPACE tbs];
```

The complete syntax of one partition description is:

```sql
PARTITION part
    [ VALUES LESS THAN (value [, ...])
    | VALUES (value [, ...])
    | VALUES DEFAULT ]
    [ TABLESPACE tbs ]
    [ LOB ( column [, ...] ) STORE AS
        ( { TABLESPACE tbs | LOGGING | NOLOGGING | BUFFER | NOBUFFER }
          [, ...] ) ]
    [ ACCESS { READ ONLY | READ WRITE | READ APPEND } ]
```

The order inside a partition is `TABLESPACE`, then `LOB ... STORE AS`, then
`ACCESS`. A `TABLESPACE` after `VALUES ...` applies to that partition, while a
`TABLESPACE` after the closing `)` applies to the whole table.

Hash partitioning does not use a `DEFAULT` partition:

```sql
CREATE TABLE [schema.]table
(
    ...
)
PARTITION BY HASH (column [, ...])
(
    PARTITION p1
        [TABLESPACE tbs]
        [LOB (lob_column [, ...]) STORE AS
            ( { TABLESPACE lob_tbs | LOGGING | NOLOGGING
              | BUFFER | NOBUFFER } [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND }],
    PARTITION p2
        [TABLESPACE tbs]
        [LOB (lob_column [, ...]) STORE AS
            ( { TABLESPACE lob_tbs | LOGGING | NOLOGGING
              | BUFFER | NOBUFFER } [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND }]
)
[ENABLE ROW MOVEMENT]
[TABLESPACE tbs];
```

List partitioning requires exactly one `DEFAULT` partition:

```sql
CREATE TABLE [schema.]table
(
    ...
)
PARTITION BY LIST (column)
(
    PARTITION p1 VALUES (value [, ...])
        [TABLESPACE tbs]
        [LOB (lob_column [, ...]) STORE AS
            ( { TABLESPACE lob_tbs | LOGGING | NOLOGGING
              | BUFFER | NOBUFFER } [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND }],
    PARTITION pdefault VALUES DEFAULT
        [TABLESPACE tbs]
        [LOB (lob_column [, ...]) STORE AS
            ( { TABLESPACE lob_tbs | LOGGING | NOLOGGING
              | BUFFER | NOBUFFER } [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND }]
)
[ENABLE ROW MOVEMENT]
[TABLESPACE tbs];
```

`RANGE_USING_HASH` uses range partitions, but the boundaries are calculated from
the remainder of the key hash divided by 1000; the `DEFAULT` partition is
required:

```sql
CREATE TABLE [schema.]table
(
    ...
)
PARTITION BY RANGE_USING_HASH (column)
(
    PARTITION p1 VALUES LESS THAN (value)
        [TABLESPACE tbs]
        [LOB (lob_column [, ...]) STORE AS
            ( { TABLESPACE lob_tbs | LOGGING | NOLOGGING
              | BUFFER | NOBUFFER } [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND }],
    PARTITION pdefault VALUES DEFAULT
        [TABLESPACE tbs]
        [LOB (lob_column [, ...]) STORE AS
            ( { TABLESPACE lob_tbs | LOGGING | NOLOGGING
              | BUFFER | NOBUFFER } [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND }]
)
[ENABLE ROW MOVEMENT]
[TABLESPACE tbs];
```

The `DEFAULT` partition is required for `RANGE_USING_HASH` and `LIST`;
omitting it raises `ERR-31263`. For `RANGE` it is optional but recommended:
it receives values above the last boundary and `NULL`. In all methods it
collects values that do not belong to the other partitions. A range or hash
key can contain up to 32 columns; a list or `RANGE_USING_HASH` key contains
exactly one column.

| Parameter | Required | Default | Description |
|---|---|---|---|
| `RANGE` | Required method choice | — | Range partitioning by upper bound. |
| `HASH` | Required method choice | — | Uniform distribution by key hash. |
| `LIST` | Required method choice | — | Partitioning by an explicit value list. |
| `RANGE_USING_HASH` | Required method choice | — | Ranges by the key hash remainder modulo 1000. |
| `column [, ...]` | Required | — | Partition key; `LIST` and `RANGE_USING_HASH` use one column. |
| `VALUES LESS THAN (...)` | Required for `RANGE` and `RANGE_USING_HASH` | — | Exclusive upper bound of the partition. |
| `VALUES (...)` | Required for `LIST` | — | Partition value list. |
| `VALUES DEFAULT` | Required for `RANGE_USING_HASH` and `LIST`; optional for `RANGE` | — | Partition for values outside the other ranges and for `NULL`. |
| `TABLESPACE tbs` in a partition | Optional | Table tablespace | Storage location of that partition. |
| `TABLESPACE tbs` after the partition list | Optional | User `DEFAULT TABLESPACE` | Storage location of the table and of partitions without their own `TABLESPACE`. |
| `LOB ... STORE AS` | Optional | Partition tablespace | Separate storage location for partition LOB columns. |
| `ACCESS ...` | Optional | `READ WRITE` | Partition access mode. |
| `ENABLE ROW MOVEMENT` | Optional | `DISABLE` | Allows a row to move to another partition when its key changes. |

If a partition option is omitted, the partition is stored in the table
tablespace and LOB data in the partition tablespace. Row movement between
partitions is disabled by default, so changing a key raises an error.

### 4.5. CREATE TABLE AS SELECT

`CREATE TABLE ... AS SELECT` creates a table from a query result:

```sql
CREATE [GLOBAL TEMPORARY] TABLE [schema.]table
    [ ( { column_name [ column_constraint ] | table_constraint } [, ...] ) ]
    [ ON COMMIT { DELETE | PRESERVE } ROWS ]
    [ PARTITION BY { RANGE | HASH | LIST | RANGE_USING_HASH }
        ( column [, ...] ) ( PARTITION part [, ...] ) ]
    [ { ENABLE | DISABLE } ROW MOVEMENT ]
    [ MAXROWS n ]
    [ ACCESS { READ ONLY | READ WRITE | READ APPEND } ]
    [ TABLESPACE tbs ]
    [ PCTFREE n ] [ PCTUSED n ]
    [ INITRANS n ] [ MAXTRANS n ]
    [ STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n ) ]
    [ { COMPRESSED | UNCOMPRESSED } LOGGING ]
    [ { LOGGING | NOLOGGING } ]
    [ PARALLEL n | NOPARALLEL ]
    [ LOB ( column [, ...] ) STORE AS
        ( { TABLESPACE tbs | LOGGING | NOLOGGING | BUFFER | NOBUFFER }
          [, ...] ) ]
AS query;
```


| Parameter | Required | Default | Description |
|---|---|---|---|
| `CREATE TABLE ... AS SELECT` | Required form | — | Creates a table from a query result. |
| `( column_definition \| table_constraint ) [, ...]` | Optional | Query column names | Explicit column names and constraints for the new table. |
| `SELECT ...` | Required | — | Query that determines types and data. |
| `TABLESPACE tbs` | Optional | User's `DEFAULT TABLESPACE` | Placement of the new table. |

Column types come from the query: a data type must not be specified in the
CTAS column list (`ERR-31006`); only the column name and constraints are
allowed. The number of names in the column list must match the number of query
expressions; an expression without an alias needs an explicit name. Constraints
and indexes of the source table are not created
automatically; constraints explicitly written in `CREATE TABLE` are kept.
`COMPRESS` cannot be combined with creating and populating a table in one
statement.

### 4.6. Storage options

| Clause | Purpose |
|---|---|
| `TABLESPACE tbs` | Places the table and its segment. |
| `MAXROWS n` | Maximum number of rows; incompatible with partitioning. |
| `LOGGING` / `NOLOGGING` | Controls logging of table changes. |
| `COMPRESS (column [, ...])` | Dictionary compression for the listed columns. |
| `ACCESS READ ONLY` | Read-only; DML is not allowed. |
| `ACCESS READ WRITE` | Normal mode; the default. |
| `ACCESS READ APPEND` | Only new rows can be inserted. |
| `STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n )` | Extent parameters: `INITEXTENTS`, `NEXTEXTENTS`, `MINEXTENTS`, `MAXEXTENTS`. |
| `PCTFREE`, `PCTUSED`, `INITRANS`, `MAXTRANS` | Page and transaction-slot parameters for a disk table. |

Primary-key columns, unique-key columns and `TIMESTAMP` cannot be compressed.
For a disk table, LOB data can be placed in a separate tablespace with
`LOB (column) STORE AS (TABLESPACE tbs)`. For a memory table, LOB data is stored
together with the table.

### 4.7. Altering a table

`ALTER TABLE` changes the definition of an existing table. The main forms are:

| Form | Required | Default | Description |
|---|---|---|---|
| `ADD [COLUMN] (...)` | Choice | — | Adds columns and/or constraints. |
| `DROP [COLUMN] column` | Choice | — | Drops one column. |
| `DROP [COLUMN] (column1, column2)` | Choice | — | Drops several columns. |
| `MODIFY [COLUMN] column ...` | Choice | — | Changes the type, `DEFAULT`, `NOT NULL` or removes encryption (`DECRYPT`) of one column. |
| `MODIFY [COLUMN] (column1 ..., column2 ...)` | Choice | — | Changes several columns. |
| `ALTER [COLUMN] ... SET/DROP DEFAULT` | Choice | — | Changes or removes the default value. |
| `ALTER [COLUMN] ... NULL/NOT NULL` | Choice | — | Changes nullable status. |
| `ALTER [COLUMN] LOB ... STORE AS` | Choice | — | Changes storage attributes of a LOB column. |
| `RENAME COLUMN ... TO ...` | Choice | — | Renames a column. |
| `RENAME TO new_table` | Choice | — | Renames the table. |
| `ADD table_constraint` | Choice | — | Adds a constraint. |
| `RENAME CONSTRAINT ... TO ...` | Choice | — | Renames a constraint. |
| `DROP CONSTRAINT name` | Choice | — | Drops a constraint by name. |
| `MODIFY CONSTRAINT ... ENABLE/DISABLE` | Choice | Constraint enabled | Enables or disables a constraint. |
| `DROP PRIMARY KEY [CASCADE]` | Choice | No cascade | Drops the primary key; `CASCADE` drops dependent foreign keys. |
| `DROP UNIQUE (columns) [CASCADE]` | Choice | No cascade | Drops a unique key by columns. |
| `DROP LOCALUNIQUE (columns) [CASCADE]` | Choice | No cascade | Drops a local unique key of a partitioned table. |
| `ADD PARTITION ...` | Choice | — | Adds a partition. |
| `DROP PARTITION ...` | Choice | — | Drops a partition and its rows. |
| `MERGE PARTITIONS ... INTO PARTITION ...` | Choice | — | Merges two partitions into one. |
| `SPLIT PARTITION ... INTO (...)` | Choice | — | Splits a partition by `AT` or `VALUES`. |
| `RENAME PARTITION ... TO ...` | Choice | — | Renames a partition. |
| `TRUNCATE PARTITION ...` | Choice | — | Removes all rows from a partition. |
| `COALESCE PARTITION` | Choice | — | Merges hash partitions. |
| `ALTER PARTITION ... TABLESPACE ...` | Choice | — | Changes the tablespace of a partition, its indexes and LOB data. |
| `ENABLE` / `DISABLE ROW MOVEMENT` | Choice | `DISABLE` | Allows or forbids moving rows between partitions. |
| `MAXROWS n` | Choice | Unlimited | Changes the row limit. |
| `ALL INDEX ENABLE/DISABLE` | Choice | Indexes enabled | Enables or disables all indexes of the table. |
| `ACCESS ...` | Choice | `READ WRITE`, `USABLE` | Changes the access mode of the table or partition. |
| `LOGGING` / `NOLOGGING` | Choice | `LOGGING` | Changes the logging mode. |
| `PARALLEL n` / `NOPARALLEL` | Choice | Server chooses the degree | Changes parallelism for table operations. |
| `COMPRESSED` / `UNCOMPRESSED LOGGING` | Choice | `UNCOMPRESSED LOGGING` | Enables or disables log compression. |
| `PCTFREE`, `PCTUSED`, `INITRANS`, `MAXTRANS` | Choice | Table values | Changes physical attributes of a disk table. |
| `STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n )` | Choice | Segment values | Changes extent attributes. |
| `COMPACT [PARTITION ...] [MAXPAGES n]` | Choice | All pages | Returns empty pages to the tablespace. |
| `ALLOCATE EXTENT [(SIZE n [K \| M \| G])]` | Choice | Default size | Allocates an additional extent to the table. |
| `REORGANIZE [COLUMN] ...` | Choice | — | Reorganizes table or LOB column space. |
| `ADD` / `DROP SUPPLEMENTAL LOG DATA (ALL) COLUMNS` | Choice | Supplemental logging disabled | Enables or disables supplemental logging for replication. |
| `REPLACE old_table [PARTITION ...]` | Choice | — | Replaces a table during online tablespace alteration. |
| `ALTER TABLESPACE new_tablespace` | Choice | — | Moves the table to another tablespace. |
| `TOLERATE DATA LOSS` | Optional | No | Allows narrowing a type with data loss. |


```sql
ALTER TABLE [schema.]table
    ADD [COLUMN] ( column_definition | table_constraint [, ...] )
    [LOB ( column ) STORE AS ( lob_storage_attribute [, ...] )]
    [(PARTITION part LOB ( column ) STORE AS ( lob_storage_attribute [, ...] ), ...)]
    [COMPRESS ( column [, ...] )];

ALTER TABLE [schema.]table
    ALTER [COLUMN] ( column
        { SET DEFAULT expression | DROP DEFAULT | NULL | NOT NULL } );
ALTER TABLE [schema.]table
    ALTER [COLUMN] LOB ( column [, ...] ) STORE AS ( lob_storage_attribute [, ...] );
ALTER TABLE [schema.]table
    ALTER [COLUMN] LOB STORE AS ( lob_storage_attribute [, ...] );

ALTER TABLE [schema.]table
    MODIFY [COLUMN] column data_type
        [ FIXED | VARIABLE | VARIABLE LARGE ]
        [ IN ROW n ]
        [ TOLERATE DATA LOSS ]
        [ DEFAULT expression ]
        [ NULL | NOT NULL ];
ALTER TABLE [schema.]table
    MODIFY [COLUMN] ( column data_type ..., column data_type ... );

ALTER TABLE [schema.]table
    MODIFY [COLUMN] column DECRYPT;

ALTER TABLE [schema.]table DROP [COLUMN] column;
ALTER TABLE [schema.]table DROP [COLUMN] ( column [, ...] );

ALTER TABLE [schema.]table ADD table_constraint;
ALTER TABLE [schema.]table RENAME CONSTRAINT old_name TO new_name;
ALTER TABLE [schema.]table DROP CONSTRAINT name;
ALTER TABLE [schema.]table MODIFY CONSTRAINT name { ENABLE | DISABLE };
ALTER TABLE [schema.]table DROP PRIMARY KEY [CASCADE];
ALTER TABLE [schema.]table DROP UNIQUE ( column [, ...] ) [CASCADE];
ALTER TABLE [schema.]table DROP LOCALUNIQUE ( column [, ...] ) [CASCADE];

ALTER TABLE [schema.]table RENAME TO new_table;
ALTER TABLE [schema.]table RENAME COLUMN old_name TO new_name;
ALTER TABLE [schema.]table MAXROWS n;
ALTER TABLE [schema.]table ALL INDEX { ENABLE | DISABLE };
ALTER TABLE [schema.]table ACCESS
    { READ ONLY | READ WRITE | READ APPEND | USABLE | UNUSABLE };

ALTER TABLE [schema.]table { LOGGING | NOLOGGING };
ALTER TABLE [schema.]table { PARALLEL n | NOPARALLEL };
ALTER TABLE [schema.]table { COMPRESSED | UNCOMPRESSED } LOGGING;
ALTER TABLE [schema.]table [PCTFREE n] [PCTUSED n] [INITRANS n] [MAXTRANS n];
ALTER TABLE [schema.]table STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n );
ALTER TABLE [schema.]table COMPACT [PARTITION part] [MAXPAGES n];
ALTER TABLE [schema.]table ALLOCATE EXTENT [(SIZE n [K | M | G])];
ALTER TABLE [schema.]table REORGANIZE [COLUMN] column;
ALTER TABLE [schema.]table REORGANIZE [COLUMN] ( column [, ...] );
ALTER TABLE [schema.]table
    { ADD | DROP } SUPPLEMENTAL LOG DATA (ALL) COLUMNS;

ALTER TABLE [schema.]table REPLACE old_table [PARTITION part]
    [USING PREFIX index_name] [RENAME FORCE] [IGNORE FOREIGN KEY CHILD];
ALTER TABLE [schema.]table ALTER TABLESPACE new_tablespace;

ALTER TABLE [schema.]table
    ADD PARTITION part
        [VALUES LESS THAN ( value [, ...] )]
        [TABLESPACE tbs]
        [LOB ( column ) STORE AS ( lob_storage_attribute [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND | USABLE | UNUSABLE }]
        [INDEX ( index_name PARTITION index_part [TABLESPACE tbs] [, ...] )];
ALTER TABLE [schema.]table DROP PARTITION part;
ALTER TABLE [schema.]table MERGE PARTITIONS p1, p2 INTO PARTITION new_part
    [TABLESPACE tbs]
    [LOB ( column ) STORE AS ( lob_storage_attribute [, ...] )]
    [ACCESS { READ ONLY | READ WRITE | READ APPEND | USABLE | UNUSABLE }]
    [INDEX ( index_name PARTITION index_part [TABLESPACE tbs] [, ...] )];

ALTER TABLE [schema.]table
    SPLIT PARTITION part AT ( value [, ...] ) INTO
    ( PARTITION p1 [TABLESPACE tbs]
        [LOB ( column ) STORE AS ( lob_storage_attribute [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND | USABLE | UNUSABLE }]
        [INDEX ( index_name PARTITION index_part [TABLESPACE tbs] )],
      PARTITION p2 [TABLESPACE tbs]
        [LOB ( column ) STORE AS ( lob_storage_attribute [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND | USABLE | UNUSABLE }]
        [INDEX ( index_name PARTITION index_part [TABLESPACE tbs] )] );
ALTER TABLE [schema.]table
    SPLIT PARTITION part VALUES ( value [, ...] ) INTO
    ( PARTITION p1 [TABLESPACE tbs]
        [LOB ( column ) STORE AS ( lob_storage_attribute [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND | USABLE | UNUSABLE }]
        [INDEX ( index_name PARTITION index_part [TABLESPACE tbs] )],
      PARTITION p2 [TABLESPACE tbs]
        [LOB ( column ) STORE AS ( lob_storage_attribute [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND | USABLE | UNUSABLE }]
        [INDEX ( index_name PARTITION index_part [TABLESPACE tbs] )] );

ALTER TABLE [schema.]table RENAME PARTITION part TO new_part;
ALTER TABLE [schema.]table TRUNCATE PARTITION part;
ALTER TABLE [schema.]table COALESCE PARTITION;
ALTER TABLE [schema.]table { ENABLE | DISABLE } ROW MOVEMENT;
ALTER TABLE [schema.]table ACCESS PARTITION part
    { READ ONLY | READ WRITE | READ APPEND | USABLE | UNUSABLE };
ALTER TABLE [schema.]table ALTER PARTITION part TABLESPACE tbs
    [INDEX ( index_name TABLESPACE tbs [, ...] )]
    [LOB ( column TABLESPACE tbs [, ...] )];
```

`ADD` requires the column and constraint list to be enclosed in parentheses; a
constraint can also be added by the separate `ADD table_constraint` statement
without parentheses. `MODIFY` can change the type, the default value and the
`NULL` attribute, or remove column encryption. When a type is narrowed, the
server may require `TOLERATE DATA LOSS` to explicitly allow data loss.

Constraints can be dropped by name (`DROP CONSTRAINT`) or with
`DROP PRIMARY KEY`, `DROP UNIQUE (columns)` and `DROP LOCALUNIQUE (columns)`.
When dropping a primary or unique key, `CASCADE` can be specified to drop the
dependent foreign keys.

For a partitioned table, `ALTER TABLE` can also add, drop, merge, split and
rename partitions, truncate a partition, and change its tablespace and access
mode. `ADD PARTITION` supports only a hash partition without values and a range
partition with `VALUES LESS THAN`; a list partition cannot be added this way.
`ALL INDEX`, `ACCESS`, `COMPACT`, `ALLOCATE EXTENT`, `REORGANIZE`, `STORAGE`
and `ADD/DROP SUPPLEMENTAL LOG` manage indexes, access and the table segment.
Partition operations are not allowed on a non-partitioned table.

### 4.8. Dropping, truncating and renaming a table

```sql
DROP TABLE [schema.]table [CASCADE CONSTRAINTS];
TRUNCATE TABLE [schema.]table;
RENAME [schema.]old_name TO new_name;
FLASHBACK TABLE [schema.]table_name TO BEFORE DROP [RENAME TO new_name];
PURGE TABLE [schema.]table_name;
```


| Parameter | Required | Default | Description |
|---|---|---|---|
| `DROP TABLE ... [CASCADE CONSTRAINTS]` | Required form | No cascade | Drops the table; `CASCADE CONSTRAINTS` drops dependent foreign keys. |
| `TRUNCATE TABLE ...` | Required form | — | Removes all rows while keeping the definition. |
| `RENAME old TO new` | Required form | — | Renames the table; the `TABLE` keyword is not used. |
| `FLASHBACK TABLE ... TO BEFORE DROP` | Required form | — | Restores the table from the recycle bin. |
| `RENAME TO new_name` | Optional | Original name | New name when restoring from the recycle bin. |
| `PURGE TABLE ...` | Required form | — | Permanently removes the table from the recycle bin. |

`DROP TABLE` removes the table and its data. `CASCADE CONSTRAINTS` also drops
foreign keys in other tables that reference the table being dropped.
`TRUNCATE TABLE` quickly removes all rows while keeping the table definition.
`RENAME old TO new` renames the table.

When `RECYCLEBIN_ENABLE` is set, a dropped table goes to the recycle bin. It can
be restored with `FLASHBACK TABLE` or permanently removed with `PURGE TABLE`.

### 4.9. CONJOIN and DISJOIN


| Parameter | Required | Default | Description |
|---|---|---|---|
| `CONJOIN TABLE table` | Required form | — | Name of the new partitioned table. |
| `PARTITION BY { RANGE \| LIST }` | Required | — | Partitioning method; `HASH` is not supported. |
| `TABLE source TO PARTITION part VALUES ...` | Required | — | Source table, target partition and its values. |
| `ENABLE` / `DISABLE ROW MOVEMENT` | Optional | `DISABLE` | Allows or forbids moving rows between partitions. |
| `ACCESS ...` | Optional | `READ WRITE`, `USABLE` | Access mode of the new table. |
| `TABLESPACE tbs` | Optional | User's `DEFAULT TABLESPACE` | Placement of the new table. |
| `STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n )` | Optional | Default values | Extent attributes of the new table. |
| `LOGGING` / `NOLOGGING` | Optional | `LOGGING` | Logging mode. |
| `PARALLEL n` / `NOPARALLEL` | Optional | Server chooses the degree | Parallel table creation. |
| `LOB ... STORE AS` | Optional | Default attributes | Storage attributes for LOB columns. |
| `DISJOIN TABLE table (PARTITION part TO TABLE new_table, ...)` | Required form | — | Splits partitions into separate tables. |

`CONJOIN TABLE` creates a partitioned table from several non-partitioned tables
and moves their rows into the corresponding partitions. The source tables are
dropped afterwards.

```sql
CONJOIN TABLE table
    PARTITION BY { RANGE | LIST } ( column [, ...] )
    (
        TABLE source_table TO PARTITION part
            { VALUES LESS THAN ( value [, ...] )
            | VALUES ( value [, ...] )
            | VALUES DEFAULT }
        [, ...]
    )
    [{ ENABLE | DISABLE } ROW MOVEMENT]
    [ACCESS { READ ONLY | READ WRITE | READ APPEND | USABLE | UNUSABLE }]
    [TABLESPACE tbs]
    [PCTFREE n] [PCTUSED n] [INITRANS n] [MAXTRANS n]
    [STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n )]
    [{COMPRESSED | UNCOMPRESSED} LOGGING]
    [LOGGING | NOLOGGING]
    [PARALLEL n | NOPARALLEL]
    [LOB ( column [, ...] ) STORE AS
        ( { TABLESPACE tbs | LOGGING | NOLOGGING | BUFFER | NOBUFFER }
          [, ...] )];

DISJOIN TABLE table
    ( PARTITION part TO TABLE new_table [, ...] );
```

```sql
CONJOIN TABLE t3
PARTITION BY LIST (i1)
(
    TABLE t1 TO PARTITION p1 VALUES (1, 2, 3),
    TABLE t2 TO PARTITION p2 VALUES DEFAULT
)
TABLESPACE tbs3;
```

Range and list partitioning are supported; hash partitioning is not used. The
source tables must match in the number, names, order and types of columns, as
well as in `CHECK` and `NOT NULL` constraints. The new table's schema must match
the source tables' schema. Source tables must not contain hidden, protected or
compressed columns, or event triggers. After `CONJOIN`, data that does not match
a partition key may end up in a partition, so the result should be checked.

`DISJOIN TABLE` performs the reverse operation and extracts partitions into
separate tables:

```sql
DISJOIN TABLE t3
(
    PARTITION p1 TO TABLE t1,
    PARTITION p2 TO TABLE t2
);
```

Source and new table names are specified without a schema name.

### 4.10. Table limits

- A table can have at most 1024 columns.
- A table can have at most one primary key.
- A primary key, unique key or index can contain up to 32 columns.
- The total number of indexes, primary keys and unique keys per table is at most 1024.
- `MAXROWS` cannot be specified for a partitioned table.
- Temporary tables cannot be partitioned, do not support foreign keys and can only be placed in a volatile tablespace.
- A `RANGE` or `HASH` partition key can contain up to 32 columns; a `LIST` key can contain one column.
- `NUMBER` without arguments is `FLOAT`, not `NUMERIC`; see [Data types](data-types.md).
- A table can have at most one `TIMESTAMP` column.
- A direct key (`DIRECTKEY`) cannot be created for a disk table.
- System tablespaces cannot be dropped.

## 5. Indexes

An index speeds up searches and constraint checks. Creation syntax:

```sql
CREATE [UNIQUE | LOCALUNIQUE] INDEX [schema.]index
ON [schema.]table ( expression [ASC | DESC] [, ...] )
[ LOCAL [ ( PARTITION index_partition ON table_partition
           [ TABLESPACE tbs ] [, ...] ) ] ]
[ INDEXTYPE IS { BTREE | RTREE } ]
[ DIRECTKEY [ MAXSIZE n ] ]
[ SET PERSISTENT = { ON | OFF } ]
[ TABLESPACE tbs | PARALLEL n | NOPARALLEL
| LOGGING | NOLOGGING [ FORCE | NOFORCE ] ]
[ INITRANS n ] [ MAXTRANS n ]
[ STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n ) ];
```


| Parameter | Required | Default | Description |
|---|---|---|---|
| `UNIQUE` | Optional | Regular index | Rejects duplicate key values. |
| `LOCALUNIQUE` | Optional | — | Uniqueness within each local index partition; requires `LOCAL`. |
| `[schema.]index` | Required | Current user schema | Index name. |
| `ON [schema.]table` | Required | — | Table for which the index is built. |
| `expression [ASC \| DESC]` | Required | `ASC` | Index key; deterministic expressions are allowed. |
| `INDEXTYPE IS` | Optional | `BTREE` | Index type: `BTREE` or `RTREE`. `TDRTREE` is parsed by the grammar but is not registered in the system and raises `ERR-11059`. |
| `DIRECTKEY` | Optional | No | Direct key in index nodes; memory tables only. |
| `MAXSIZE n` | Optional | `8` bytes | Maximum direct-key size. |
| `LOCAL` | Optional | Regular index | Creates a local index with one partition per table partition. |
| `PARTITION index_partition ON table_partition` | Required inside `LOCAL (...)` | — | Maps an index partition to a table partition. |
| `TABLESPACE tbs` | Optional | Owner's `DEFAULT TABLESPACE` | Index or index-partition placement; ignored for memory indexes. |
| `SET PERSISTENT = { ON \| OFF }` | Optional | Property value | Enables or disables the `PERSISTENT` index property. |
| `LOGGING` / `NOLOGGING` | Optional | `LOGGING` | Logging during index creation. |
| `FORCE` / `NOFORCE` | Optional | Not set | Forces or prevents immediate writing of a disk index. |
| `PARALLEL n` / `NOPARALLEL` | Optional | Server chooses thread count | Parallel index build. |
| `INITRANS n [MAXTRANS n]` | Optional | `INDEX_INITRANS = 8`, `INDEX_MAXTRANS = 50` | Initial and maximum transaction slots per index block. |
| `STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n )` | Optional | Segment values | Index extent attributes. |

The default is a B+ tree (`BTREE`). `RTREE` is used for spatial data;
`TDRTREE` is unavailable in the verified build. An index can be built on an
expression, not only on a column; functions
in the expression must be deterministic. An index can contain up to 32 columns.

For a partitioned table, a regular index is created by default. The `LOCAL`
keyword creates a local index with one partition per table partition; a local
index can be either `BTREE` or `RTREE` (uniqueness is not supported for
`RTREE`). `LOCALUNIQUE` requires uniqueness within each index partition and
requires `LOCAL`.

`DIRECTKEY` creates an index whose nodes store the key value itself. Such an
index is allowed only for a memory table, cannot be built on a compressed or
encrypted column, and uses the first column of a composite key. Without
`MAXSIZE`, the maximum direct-key size is 8 bytes.

An index created for a `PRIMARY KEY` or `UNIQUE` constraint cannot be dropped
with `DROP INDEX`: drop the constraint with `ALTER TABLE` first.

```sql
ALTER INDEX [schema.]index
    { REBUILD [ PARTITION partition_name [ TABLESPACE tbs ] ]
    | RENAME TO new_index_name
    | SET PERSISTENT = { ON | OFF }
    | SET DIRECTKEY = { ON | OFF }
    | SET DIRECTKEY MAXSIZE n
    | AGING
    | REORGANIZATION
    | ALLOCATE EXTENT [ ( SIZE n [K | M | G] ) ]
    | STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n )
    | INITRANS n | MAXTRANS n };

DROP INDEX [schema.]index;
```


| Operation | Required | Default | Description |
|---|---|---|---|
| `REBUILD` | Optional operation | — | Rebuilds the index or the specified partition. |
| `PARTITION partition_name` | Optional | Entire index | Limits rebuild to one partition. |
| `TABLESPACE tbs` | Optional | Previous tablespace | New placement during partition rebuild. |
| `RENAME TO new_index_name` | Optional operation | — | Renames the index. |
| `SET DIRECTKEY = { ON \| OFF }` | Optional operation | — | Enables the direct key or converts it back to a regular index. |
| `SET DIRECTKEY MAXSIZE n` | Optional operation | `MAXSIZE 8` | Enables the direct key and sets its size limit. |
| `SET PERSISTENT = { ON \| OFF }` | Optional operation | Property value | Enables or disables the `PERSISTENT` property. |
| `AGING` | Optional operation | — | Records the commit SCN in an index page and removes old node versions; disk indexes only. |
| `REORGANIZATION` | Optional operation | — | Reorganizes memory B-tree index space. |
| `ALLOCATE EXTENT [(SIZE n [K \| M \| G])]` | Optional operation | Default size | Allocates an additional extent to the index. |
| `STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n )` | Optional operation | Segment values | Changes index extent attributes. |
| `DROP INDEX [schema.]index_name` | Required form | — | Drops the index; constraint indexes are dropped with `ALTER TABLE`. |

`REBUILD` rebuilds an index or its partition, and `RENAME` renames the index.
`SET DIRECTKEY` and `SET PERSISTENT` apply to memory indexes (`ERR-111A5` and
`ERR-312C9` on a disk index); `AGING` applies to disk indexes; `REORGANIZATION`
applies to memory B-tree indexes. `ALLOCATE EXTENT`, `STORAGE`,
`INITRANS` and `MAXTRANS` maintain the index segment.

## 6. Views

A regular view stores only a query, not data. Syntax:

```sql
CREATE [OR REPLACE] [FORCE | NO FORCE] VIEW [schema.]view
    [ ( column [, ...] ) ]
    AS query
    [ WITH READ ONLY ];

ALTER VIEW [schema.]view COMPILE;
DROP VIEW [schema.]view;
```


| Parameter | Required | Default | Description |
|---|---|---|---|
| `OR REPLACE` | Optional | No | Replaces an existing view without dropping it. |
| `FORCE` / `NO FORCE` | Optional | `NO FORCE` | Creates the view even if compilation fails, or requires successful compilation. |
| `[schema.]view` | Required | Current user schema | View name. |
| `(column [, ...])` | Optional | Query column names | Explicit view column names. |
| `AS query` | Required | — | Defining query. |
| `WITH READ ONLY` | Optional | No | Prevents data changes through the view. |
| `ALTER VIEW ... COMPILE` | Required form | — | Recompiles the view. |
| `DROP VIEW ...` | Required form | — | Drops the view. |

`OR REPLACE` replaces an existing view without dropping it. `FORCE` creates the
view even if compilation fails; such a view remains invalid until it compiles
successfully. With the default `NO FORCE` a compilation failure aborts the
statement. `WITH READ ONLY` prevents data changes through the view. A view
can contain up to 1024 expressions; changing data through a view requires the
appropriate privileges on the underlying objects.

A materialized view stores the query result. In DBVM it is read-only, and
refresh is complete:

```sql
CREATE MATERIALIZED VIEW [schema.]mv
    [ ( column [, ...] ) ]
    [ PARTITION BY { RANGE | HASH | LIST | RANGE_USING_HASH }
        ( column [, ...] ) ( PARTITION part [, ...] ) ]
    [ { ENABLE | DISABLE } ROW MOVEMENT ]
    [ MAXROWS n ]
    [ TABLESPACE tbs ]
    [ INITRANS n ] [ MAXTRANS n ]
    [ STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n ) ]
    [ { COMPRESSED | UNCOMPRESSED } LOGGING ]
    [ { LOGGING | NOLOGGING } ]
    [ PARALLEL n | NOPARALLEL ]
    [ LOB ( column [, ...] ) STORE AS
        ( { TABLESPACE tbs | LOGGING | NOLOGGING | BUFFER | NOBUFFER }
          [, ...] ) ]
    [ BUILD { IMMEDIATE | DEFERRED } ]
    [ REFRESH { FORCE | COMPLETE } [ ON DEMAND ] ]
AS query;

ALTER MATERIALIZED VIEW [schema.]mv
    REFRESH { { FORCE | COMPLETE } [ ON DEMAND ] | ON DEMAND };
DROP MATERIALIZED VIEW [schema.]mv;
```


| Parameter | Required | Default | Description |
|---|---|---|---|
| `[schema.]mv` | Required | Current user schema | Materialized view name. |
| `( column [, ...] )` | Optional | Query column names | Explicit column names of the materialized view. |
| `BUILD IMMEDIATE` / `BUILD DEFERRED` | Optional | `BUILD IMMEDIATE` | Populates the result at creation time or postpones population. |
| `TABLESPACE tbs` | Optional | User's `DEFAULT TABLESPACE` | Result placement. |
| `REFRESH FORCE [ON DEMAND]` | Optional | `REFRESH FORCE ON DEMAND` | Refresh on request; `FORCE` chooses the available method. |
| `REFRESH COMPLETE [ON DEMAND]` | Optional | — | Full refresh of the result on request. |
| `AS query` | Required | — | Query whose result is stored. |
| `ALTER MATERIALIZED VIEW ... REFRESH ...` | Required form | — | Performs a `FORCE` or `COMPLETE` refresh on request. |
| `DROP MATERIALIZED VIEW ...` | Required form | — | Drops the materialized view and its internal objects. |

A materialized view can have its own tablespace and refresh rule.
`BUILD IMMEDIATE` and `BUILD DEFERRED` are supported, as are `FORCE` and
`COMPLETE` refresh at `ON DEMAND` time. The grammar accepts `FAST`, `ON COMMIT`
and `NEVER REFRESH`, but the server rejects them as unsupported (`ERR-31376`
for `REFRESH FAST`). A bare
`REFRESH` in `ALTER MATERIALIZED VIEW` is invalid: specify `FORCE`, `COMPLETE`
or `ON DEMAND`.

## 7. Sequences

A sequence generates numeric values independently of tables:

```sql
CREATE SEQUENCE [schema.]seq
    [ START WITH n ]
    [ INCREMENT BY n ]
    [ { MINVALUE n | NOMINVALUE } ]
    [ { MAXVALUE n | NOMAXVALUE } ]
    [ { CYCLE | NOCYCLE } ]
    [ { CACHE n | NOCACHE } ]
    [ LOCAL | SHARD [ FIXED ] ]
    [ { ENABLE | DISABLE } SYNC TABLE ];
```


| Parameter | Required | Default | Description |
|---|---|---|---|
| `[schema.]seq` | Required | Current user schema | Sequence name. |
| `START WITH n` | Optional | `MINVALUE` for ascending, `MAXVALUE` for descending | First generated value. |
| `INCREMENT BY n` | Optional | `1` | Value step. |
| `MINVALUE n` / `NOMINVALUE` | Optional | `1` ascending, `-9223372036854775806` descending | Minimum value. |
| `MAXVALUE n` / `NOMAXVALUE` | Optional | `9223372036854775806` ascending, `-1` descending | Maximum value. |
| `CYCLE` / `NOCYCLE` | Optional | `NOCYCLE` | Continues from the opposite boundary after reaching a limit. |
| `CACHE n` / `NOCACHE` | Optional | `CACHE 20` | Number of values cached in memory; `NOCACHE` disables the cache. |
| `LOCAL` | Optional choice | — | Local sequence in a sharded configuration. |
| `SHARD [FIXED]` | Optional choice | — | Sharded sequence; `FIXED` fixes the scale. |
| `ENABLE` / `DISABLE` `SYNC TABLE` | Optional | `DISABLE` | Creates or omits the sequence replication service table. |

`START WITH` sets the first value, and `INCREMENT BY` sets the step (1 by
default). `CYCLE` allows generation to continue from the opposite boundary
after reaching `MAXVALUE` or `MINVALUE`. `CACHE` sets the number of values
cached in memory; 20 values are cached by default. `LOCAL` and `SHARD [FIXED]`
set the locality of the sequence in a sharded configuration. `ENABLE SYNC TABLE`
creates the `<sequence_name>$seq` service table for sequence replication.

```sql
ALTER SEQUENCE [schema.]seq
    { [ START WITH n ]
      [ INCREMENT BY n ]
      [ { MINVALUE n | NOMINVALUE } ]
      [ { MAXVALUE n | NOMAXVALUE } ]
      [ { CYCLE | NOCYCLE } ]
      [ { CACHE n | NOCACHE } ]
      [ RESTART [ WITH n ] ]
      [ LOCAL | SHARD [ FIXED ] ]
    | { ENABLE | DISABLE } SYNC TABLE
    | FLUSH CACHE };

DROP SEQUENCE [schema.]seq;
```

`CREATE SEQUENCE` does not accept `RESTART`; use `ALTER SEQUENCE` instead.
`START WITH` changes the initial value, and `RESTART [WITH n]` changes the
current value (without `WITH` it resets to `MINVALUE` or `MAXVALUE`).
`FLUSH CACHE` clears the cache; it is a separate form of `ALTER SEQUENCE` and
cannot be combined with other options in one statement. The value `seq.CURRVAL`
is available only after the first access to `seq.NEXTVAL` in the current
session.

## 8. Synonyms

A synonym is an alternative name for a table, view, sequence, procedure,
function or another synonym:

```sql
CREATE [OR REPLACE] [PUBLIC] SYNONYM [schema.]synonym
    FOR [schema.]object;

DROP [PUBLIC] SYNONYM [schema.]synonym;
```


| Parameter | Required | Default | Description |
|---|---|---|---|
| `OR REPLACE` | Optional | No | Replaces an existing synonym. |
| `PUBLIC` | Optional | Private synonym | Makes the synonym available to all users. |
| `[schema.]synonym` | Required | Current user schema | Synonym name. |
| `FOR [schema.]object` | Required | — | Object for which the alias is created. |
| `DROP [PUBLIC] SYNONYM ...` | Required form | — | Drops a public or private synonym. |

A private synonym is visible only to its owner, while a public synonym is
visible to all users. A synonym shares a namespace with tables, views and
sequences, so its name must be unique within the schema. The target object may
not exist yet; accessing the synonym requires privileges on the object itself.

## 9. Users and roles

A user is created with a password and, optionally, default tablespaces:

```sql
CREATE USER name IDENTIFIED BY password
    [DEFAULT TABLESPACE tbs]
    [TEMPORARY TABLESPACE tbs]
    [ACCESS tbs { ON | OFF }]
    [LIMIT (limit_option [, ...])]
    [{ ENABLE | DISABLE } TCP];

ALTER USER name
    { IDENTIFIED BY password
    | DEFAULT TABLESPACE tbs
    | TEMPORARY TABLESPACE tbs
    | ACCESS tbs { ON | OFF } [ ACCESS tbs { ON | OFF } ... ]
    | LIMIT (limit_option [, ...])
    | ACCOUNT { LOCK | UNLOCK }
    | { ENABLE | DISABLE } TCP };

DROP USER name [CASCADE];

limit_option ::=
    { FAILED_LOGIN_ATTEMPTS | PASSWORD_LOCK_TIME | PASSWORD_LIFE_TIME
    | PASSWORD_GRACE_TIME | PASSWORD_REUSE_MAX | PASSWORD_REUSE_TIME }
        { n | UNLIMITED }
  | PASSWORD_VERIFY_FUNCTION function;
```


| Parameter | Required | Default | Description |
|---|---|---|---|
| `name` | Required | — | Unique user name. |
| `IDENTIFIED BY password` | Required | — | User password. |
| `DEFAULT TABLESPACE tbs` | Optional | System memory default tablespace | Tablespace for user objects. |
| `TEMPORARY TABLESPACE tbs` | Optional | System temporary tablespace | Tablespace for intermediate query results. |
| `ACCESS tbs { ON \| OFF }` | Optional | Access is determined by privileges | Grants or denies the user access to a tablespace. |
| `LIMIT (...)` | Optional | Password policies disabled | List of password policy limits; the options are listed below. |
| `ENABLE` / `DISABLE TCP` | Optional | TCP enabled | Allows or denies the user's TCP connections. |
| `ALTER USER ... IDENTIFIED BY` | Choice in `ALTER` | — | Changes the password. |
| `ALTER USER ... DEFAULT TABLESPACE` | Choice in `ALTER` | — | Changes the default tablespace. |
| `ACCOUNT LOCK` / `ACCOUNT UNLOCK` | Choice in `ALTER` | Account unlocked | Locks or unlocks the account. |
| `DROP USER name [CASCADE]` | Required form | No cascade | Drops the user; `CASCADE` drops objects in the user's schema. |

`LIMIT` options:

| Parameter | Required | Default | Description |
|---|---|---|---|
| `FAILED_LOGIN_ATTEMPTS` | Optional | No policy | Failed logins before lockout; `UNLIMITED` removes the limit. |
| `PASSWORD_LOCK_TIME` | Optional | No policy | Days before automatic unlock. |
| `PASSWORD_LIFE_TIME` | Optional | No policy | Password lifetime in days. |
| `PASSWORD_GRACE_TIME` | Optional | No policy | Grace period in days after password expiry. |
| `PASSWORD_REUSE_TIME` | Optional | No policy | Days after which a password may be reused. |
| `PASSWORD_REUSE_MAX` | Optional | No policy | Number of password changes before a password may be reused. |
| `PASSWORD_VERIFY_FUNCTION` | Optional | No verification | Password verification callback that returns `TRUE`. |

Options in `CREATE USER` may be listed in any order. `ALTER USER` changes
exactly one option per statement; only the `ACCESS` list may repeat. `ACCOUNT
LOCK` and `ACCOUNT UNLOCK` are available only in `ALTER USER`. Only `SYS` or a
user with the corresponding system privilege can create users and change their
parameters. A user can change their own password.
`DROP USER`
removes the user; if the schema contains objects, `CASCADE` is required,
otherwise the statement fails.

A role is a named set of privileges:

```sql
CREATE ROLE role_name;
DROP ROLE role_name;
```


| Parameter | Required | Default | Description |
|---|---|---|---|
| `role_name` | Required | — | Unique role name. |
| `CREATE ROLE` | Required form | — | Creates a role without privileges. |
| `DROP ROLE` | Required form | — | Drops the role. |

A newly created role has no privileges. Privileges are granted to the role and
then the role is granted to a user with `GRANT`; their syntax and privilege
management are described in [DCL](dcl.md). The user must reconnect to the
database for the role's privileges to take effect.

## 10. Program objects

### 10.1. Triggers

A trigger associates a table change event with a PSM body:

```sql
CREATE [OR REPLACE] TRIGGER [schema.]trigger
    { BEFORE | AFTER | INSTEAD OF }
    { INSERT | DELETE | UPDATE [OF column [, ...]] }
    [OR { INSERT | DELETE | UPDATE [OF column [, ...]] } ...]
    ON [schema.]table
    [ REFERENCING
        { OLD | NEW } [ { ROW | TABLE } ] [ AS ] alias
        [, { OLD | NEW } [ { ROW | TABLE } ] [ AS ] alias ... ] ]
    [ { FOR EACH ROW [ { ENABLE | DISABLE } ] [ WHEN (condition) ]
      | FOR EACH STATEMENT [ { ENABLE | DISABLE } ]
      | { ENABLE | DISABLE } } ]
AS | IS
    [ DECLARE
        declaration_section ]
BEGIN
    ...
END [ trigger_name ];
/
```


| Parameter | Required | Default | Description |
|---|---|---|---|
| `OR REPLACE` | Optional | No | Replaces an existing trigger. |
| `[schema.]trigger` | Required | Current user schema | Trigger name. |
| `BEFORE` / `AFTER` / `INSTEAD OF` | Required choice | — | Firing time; `INSTEAD OF` is for views only. |
| `INSERT` / `DELETE` / `UPDATE [OF ...]` | Required choice | — | Event; several events may be specified. |
| `ON [schema.]table` | Required | — | Table or view to which the trigger is bound. |
| `REFERENCING OLD/NEW [ROW\|TABLE] AS alias` | Optional | No aliases | Aliases of the old and new row or table. |
| `FOR EACH ROW` | Optional choice | `FOR EACH STATEMENT` | Row-level firing. |
| `FOR EACH STATEMENT` | Optional choice | Yes | Fires once per statement. |
| `WHEN (condition)` | Optional | No condition | Additional condition; valid only with `FOR EACH ROW`. |
| `ENABLE` / `DISABLE` | Optional | `ENABLE` | Enables or disables the trigger; specify it either separately or inside `FOR EACH`. |
| `AS` / `IS` | Required choice | — | Starts the trigger body. |
| `END [trigger_name]` | Required | — | Ends the body; the name after `END` is optional. |
| `ALTER TRIGGER ... ENABLE/DISABLE/COMPILE` | Required form | — | Changes state or compiles the trigger. |
| `DROP TRIGGER ...` | Required form | — | Drops the trigger. |

The trigger body, variables and exception handling are described in
[PSM](psm.md). `ALTER TRIGGER` enables, disables or compiles a trigger:

```sql
ALTER TRIGGER [schema.]trigger { ENABLE | DISABLE | COMPILE };
DROP TRIGGER [schema.]trigger;
```

### 10.2. Procedures

A procedure is a named PSM block that performs operations and returns results
through `OUT` and `IN OUT` parameters; it does not return a value with `RETURN`.

```sql
CREATE [OR REPLACE] PROCEDURE [schema.]procedure
    [ ( parameter_declaration [, ...] ) ]
    [ AUTHID { DEFINER | CURRENT_USER } ]
{ AS | IS }
    [ declaration_section ]
BEGIN
    ...
END [ procedure_name ];
/

CREATE [OR REPLACE] PROCEDURE [schema.]procedure
    WRAPPED 'wrapped_source';

ALTER PROCEDURE [schema.]procedure COMPILE;
DROP PROCEDURE [schema.]procedure;
```

| Parameter | Required | Default | Description |
|---|---|---|---|
| `OR REPLACE` | Optional | No | Replaces an existing procedure. |
| `[schema.]procedure` | Required | Current user schema | Procedure name. |
| `parameter_declaration` | Optional | No parameters | Parameters in parentheses. |
| `AUTHID { DEFINER \| CURRENT_USER }` | Optional | `DEFINER` | Execution rights: owner or caller. |
| `AS` / `IS` | Required choice | — | Starts the body. |
| `declaration_section` | Optional | Empty | Local declarations. |
| `BEGIN ... END [procedure_name]` | Required | — | Executable block; the name after `END` is optional. |
| `WRAPPED 'wrapped_source'` | Alternative form | — | Loads encrypted source text instead of an open body. |
| `ALTER PROCEDURE ... COMPILE` | Required form | — | Recompiles the procedure. |
| `DROP PROCEDURE ...` | Required form | — | Drops the procedure. |

Parameters are declared as
`name [IN | OUT | IN OUT] [NOCOPY] data_type [DEFAULT expression]`. The default
mode is `IN`; `OUT` and `IN OUT` cannot have a default value; `NOCOPY` applies
to associative arrays.

### 10.3. Functions

A function is a PSM block that must return one value with `RETURN` and can be
called in SQL expressions.

```sql
CREATE [OR REPLACE] FUNCTION [schema.]function
    [ ( parameter_declaration [, ...] ) ]
    RETURN data_type
    [ DETERMINISTIC ]
    [ AUTHID { DEFINER | CURRENT_USER } ]
{ AS | IS }
    [ declaration_section ]
BEGIN
    ...
END [ function_name ];
/

CREATE [OR REPLACE] FUNCTION [schema.]function
    WRAPPED 'wrapped_source';

ALTER FUNCTION [schema.]function COMPILE;
DROP FUNCTION [schema.]function;
```

| Parameter | Required | Default | Description |
|---|---|---|---|
| `OR REPLACE` | Optional | No | Replaces an existing function. |
| `[schema.]function` | Required | Current user schema | Function name. |
| `parameter_declaration` | Optional | No parameters | Parameters in parentheses. |
| `RETURN data_type` | Required | — | Return value type. |
| `DETERMINISTIC` | Optional | Not set | Identical arguments produce an identical result. |
| `AUTHID { DEFINER \| CURRENT_USER }` | Optional | `DEFINER` | Execution rights: owner or caller. |
| `AS` / `IS` | Required choice | — | Starts the body. |
| `declaration_section` | Optional | Empty | Local declarations. |
| `BEGIN ... END [function_name]` | Required | — | Function body; must contain `RETURN`. |
| `WRAPPED 'wrapped_source'` | Alternative form | — | Loads encrypted source text instead of an open body. |
| `ALTER FUNCTION ... COMPILE` | Required form | — | Recompiles the function. |
| `DROP FUNCTION ...` | Required form | — | Drops the function. |

Parameters are declared as
`name [IN | OUT | IN OUT] [NOCOPY] data_type [DEFAULT expression]`. The default
mode is `IN`; `OUT` and `IN OUT` cannot have a default value; `NOCOPY` applies
to associative arrays.

### 10.4. Packages

A package consists of a specification and an optional body. The specification
declares externally visible variables, types, cursors and subprograms, while the
body contains their implementation and initialization.

```sql
CREATE [OR REPLACE] PACKAGE [schema.]package
    [ AUTHID { DEFINER | CURRENT_USER } ]
{ AS | IS }
    declaration_section
END [ package_name ];
/

CREATE [OR REPLACE] PACKAGE BODY [schema.]package
{ AS | IS }
    declaration_section
[ BEGIN
    initialization_section ]
END [ package_name ];
/

CREATE [OR REPLACE] PACKAGE [schema.]package
    WRAPPED 'wrapped_source';

CREATE [OR REPLACE] PACKAGE BODY [schema.]package
    WRAPPED 'wrapped_source';

ALTER PACKAGE [schema.]package
    COMPILE [ SPECIFICATION | BODY | PACKAGE ];

DROP PACKAGE [BODY] [schema.]package;
```

| Parameter | Required | Default | Description |
|---|---|---|---|
| `OR REPLACE` | Optional | No | Replaces an existing specification or body. |
| `[schema.]package` | Required | Current user schema | Package name. |
| `AUTHID DEFINER` | Optional choice | `DEFINER` | The specification runs with owner privileges; not specified in the body. |
| `AUTHID CURRENT_USER` | Optional choice | — | The specification runs with caller privileges. |
| `AS` / `IS` | Required choice | — | Starts the specification or body. |
| `declaration_section` | Optional | Empty | Specification declarations or body implementation declarations. |
| `PACKAGE BODY` | Optional | Specification only | Creates the package body; the specification must exist first. |
| `BEGIN initialization_section` | Optional | No initialization | Package initialization on first access in a session. |
| `WRAPPED 'wrapped_source'` | Alternative form | — | Loads encrypted source text of the specification or body. |
| `END [package_name]` | Required | — | Ends the specification or body; the name is optional. |
| `ALTER PACKAGE ... COMPILE` | Required form | `PACKAGE` | Recompiles the package; the specification or body can be selected. |
| `DROP PACKAGE ...` | Required form | Drops the whole package | Drops the specification and body. |
| `DROP PACKAGE BODY ...` | Required form | — | Drops only the body and keeps the specification. |

A package body cannot be created without a specification and must implement all
subprograms declared in it. Package variables exist for the duration of a
session; initialization runs once on first access to the package.

### 10.5. Libraries

A library is an external shared library whose functions are called from PSM:

```sql
CREATE [OR REPLACE] LIBRARY [schema.]library AS 'path';
ALTER LIBRARY [schema.]library COMPILE;
DROP LIBRARY [schema.]library;
```


| Parameter | Required | Default | Description |
|---|---|---|---|
| `OR REPLACE` | Optional | No | Replaces an existing library. |
| `[schema.]library` | Required | Current user schema | Library name. |
| `AS 'path'` | Required | — | Path to the shared library file. |
| `ALTER LIBRARY ... COMPILE` | Required form | — | Compiles the library. |
| `DROP LIBRARY ...` | Required form | — | Drops the library. |

The path points to a shared library file. Before using a library function, the
corresponding PSM wrapper must be declared.

### 10.6. Jobs

A job runs a stored procedure on a schedule:

```sql
CREATE JOB [schema.]job
    EXEC [schema.]procedure [( argument [, ...] )]
    START expression
    [END expression]
    [INTERVAL n { YEAR | MONTH | DAY | HOUR | MINUTE }]
    [{ ENABLE | DISABLE }]
    [COMMENT 'text'];

ALTER JOB [schema.]job SET
    { EXEC [schema.]procedure [( argument [, ...] )]
    | START expression
    | END expression
    | INTERVAL n { YEAR | MONTH | DAY | HOUR | MINUTE }
    | { ENABLE | DISABLE }
    | COMMENT 'text' };

DROP JOB [schema.]job;
```


| Parameter | Required | Default | Description |
|---|---|---|---|
| `[schema.]job` | Required | Current user schema | Job name. |
| `EXEC [schema.]procedure [(argument, ...)]` | Required | — | Stored procedure and arguments passed at run time. |
| `START expression` | Required | — | Date and time of the first run. |
| `END expression` | Optional | Not set | Date and time after which runs stop. |
| `INTERVAL n ...` | Optional | No repeat | Repeat period in `YEAR`, `MONTH`, `DAY`, `HOUR` or `MINUTE`. |
| `ENABLE` / `DISABLE` | Optional | `DISABLE` | Enables or disables the job. |
| `COMMENT 'text'` | Optional | None | Job comment. |
| `ALTER JOB ... SET ...` | Required form | — | Changes the procedure, schedule, state or comment of a job. |
| `DROP JOB ...` | Required form | — | Drops the job. |

`START` and `END` accept a `DATE` value or a `DATE` expression. `INTERVAL` sets
the repeat period. A job is disabled by default. The scheduler requires the
`JOB_SCHEDULER_ENABLE` and `JOB_THREAD_COUNT` properties. `ALTER JOB` changes
one setting per statement: the procedure, `START`, `END`, `INTERVAL`, the
`ENABLE`/`DISABLE` state or the comment. A job procedure cannot have `OUT` or
`INOUT` arguments; error messages are written to the trace file.

### 10.7. Queues

A queue stores messages and can be created with a maximum message size or with
explicitly defined columns:

```sql
CREATE QUEUE [schema.]queue
    ( size [ { FIXED | VARIABLE | VARIABLE LARGE } ] [IN ROW n] )
    [MAXROWS n]
    [DELETE { ON | OFF }]
    [TABLESPACE tbs];

CREATE QUEUE [schema.]queue
    ( column type [, ...] )
    [MAXROWS n]
    [DELETE { ON | OFF }]
    [TABLESPACE tbs];

ALTER QUEUE [schema.]queue
    { COMPACT [MAXPAGES n]
    | MSGID RESET
    | DELETE { ON | OFF } };

DROP QUEUE [schema.]queue;
```


| Parameter | Required | Default | Description |
|---|---|---|---|
| `[schema.]queue` | Required | Current user schema | Queue name; at most `QC_MAX_OBJECT_NAME_LEN − 12` bytes (normally 116). |
| `(size)` | Required choice | — | Maximum message size from 1 to 32,000 bytes. |
| `FIXED` / `VARIABLE` / `VARIABLE LARGE` | Optional | Server chooses the mode | Sets how messages are stored. |
| `IN ROW n` | Optional | No limit | Sets the message portion stored inline in the row. |
| `(column type [, ...])` | Required choice | — | Explicit queue columns; constraints and `TIMESTAMP` are not supported. |
| `MAXROWS n` | Optional | Unlimited (`MAXROW = 0`) | Maximum number of records. |
| `DELETE { ON \| OFF }` | Optional | `ON` | Allows or forbids deleting messages with `DELETE`. |
| `TABLESPACE tbs` | Optional | User's `DEFAULT TABLESPACE` | Queue placement. |
| `ALTER QUEUE ... COMPACT [MAXPAGES n]` | Optional form | — | Returns empty pages to the queue tablespace. |
| `ALTER QUEUE ... MSGID RESET` | Optional form | — | Resets the queue message ID counter. |
| `ALTER QUEUE ... DELETE { ON \| OFF }` | Optional form | `ON` | Changes whether messages may be deleted. |
| `DROP QUEUE ...` | Required form | — | Drops the queue. |

The message size is specified in bytes from 1 to 32,000. `MAXROWS` limits the
number of records; by default the number of records is unlimited (`MAXROW = 0`
in the dictionary). Creating a queue
also creates an object named `<queue_name>NEXT_MSG_ID`, so that name must not
conflict with an existing object. A queue name is limited to
`QC_MAX_OBJECT_NAME_LEN − 12` bytes.
Messages are enqueued and dequeued with `ENQUEUE` and `DEQUEUE`, which are DML statements.

## 11. Integration and services

### 11.1. Replication

Replication transfers table changes between servers. Users `SYS` and
`SYSTEM_` can create and change replication objects:

```sql
CREATE [LAZY | EAGER | NOWAIT | CONSISTENT] REPLICATION name
    [FOR { ANALYSIS | ANALYSIS PROPAGATION | PROPAGATION
         | PROPAGABLE LOGGING }]
    [AS { MASTER | SLAVE }]
    [ OPTIONS [ RECOVERY ] [ GAPLESS ] [ GROUPING ] [ DDL_REPLICATE ]
              [ V6_PROTOCOL ]
              [ OFFLINE 'dir' [, 'dir' ...] ]
              [ PARALLEL n [ size [ K | M | G ] ] ]
              [ LOCAL peer_name ] ]
    WITH { { 'remote_ip', port
             [ USING { TCP | IB } [ latency ] ] } [, ...]
         | UNIX_DOMAIN }
    [FROM schema.table [PARTITION part]
        TO schema.table [PARTITION part] [, ...]];

ALTER REPLICATION name
    { START [RETRY | CONDITIONAL | AT SN(n) | WITH OFFLINE]
    | STOP [IMMEDIATE]
    | SYNC [ONLY] [PARALLEL n]
        [TABLE schema.table [PARTITION part] [, ...]]
    | SYNC CONDITIONAL
    | QUICKSTART [RETRY]
    | RESET
    | FAILBACK
    | FAILOVER
    | FLUSH [ WAIT seconds | ALL [ WAIT seconds ] | FROM XLOGFILE ]
    | ADD TABLE replication_item
    | DROP TABLE replication_item
    | ADD HOST 'remote_ip', port
        [ USING { TCP | IB } [ latency ] ] [, ...]
    | DROP HOST 'remote_ip', port
        [ USING { TCP | IB } [ latency ] ] [, ...]
    | SET HOST 'remote_ip', port
        [ USING { TCP | IB } [ latency ] ] [, ...]
    | SET MODE { LAZY | EAGER | NOWAIT | CONSISTENT }
    | SET { RECOVERY | GAPLESS | GROUPING | DDL_REPLICATE }
        { ENABLE | DISABLE }
    | SET PARALLEL n [ size [ K | M | G ] ]
    | SET OFFLINE { ENABLE WITH 'dir' [, ...] | DISABLE }
    | DELETE ITEM_REPLACE_HISTORY };

ALTER REPLICATION TEMPORARY GET TABLE
    schema.table [PARTITION part] [, ...]
    FROM 'remote_ip', port [USING { TCP | IB } [latency]];

DROP REPLICATION name;

replication_item ::=
    FROM schema.table [PARTITION part]
    TO schema.table [PARTITION part];
```


| Parameter | Required | Default | Description |
|---|---|---|---|
| `replication_name` | Required | — | Replication object name; must be identical on both servers. |
| `LAZY` / `EAGER` / `NOWAIT` / `CONSISTENT` | Optional | `LAZY` | Change transfer and apply mode. |
| `FOR ANALYSIS` | Optional | Regular replication | Creates an Xlog Sender for log analysis. |
| `FOR ANALYSIS PROPAGATION` | Optional | — | Creates an Xlog Sender with the propagation role for analysis. |
| `FOR PROPAGATION` | Optional | — | Sends received propagable logs to the next server. |
| `FOR PROPAGABLE LOGGING` | Optional | — | Writes received logs for further propagation. |
| `AS MASTER` / `AS SLAVE` | Optional | No conflict resolution | Selects master-slave conflict resolution. |
| `OPTIONS` | Required before the option list | — | Starts the list of `RECOVERY`, `GAPLESS`, `GROUPING`, `DDL_REPLICATE`, `V6_PROTOCOL`, `OFFLINE`, `PARALLEL` and `LOCAL` options. |
| `RECOVERY` / `GAPLESS` / `GROUPING` / `DDL_REPLICATE` | Optional | Disabled | Enables recovery, gap elimination, transaction grouping or DDL replication. |
| `V6_PROTOCOL` | Optional | Off | Uses version 6 of the replication protocol. |
| `LOCAL peer_name` | Optional | No peer name | Sets the peer replication object name; it must differ from this object's name. |
| `OFFLINE 'dir'` | Optional | — | Directories for offline replication. |
| `PARALLEL n [size]` | Optional | `1` | Number of parallel appliers and buffer size. |
| `WITH 'remote_ip', port` | Required choice | — | Remote server IP address and port; several servers may be specified. |
| `WITH UNIX_DOMAIN` | Required alternative to IP | — | Connects through a UNIX-domain socket; no port is specified. |
| `USING { TCP \| IB } [latency]` | Optional | `TCP` | Connection type; `latency` is allowed only for `IB`. |
| `FROM ... TO ...` | Required for data replication | — | Matched table or partition pair; several pairs may be specified. |
| `START` / `STOP` / `SYNC` / `QUICKSTART` | Required choice for `ALTER` | — | Starts, stops, synchronizes or quick-starts replication. |
| `ADD TABLE` / `DROP TABLE` | Required choice for `ALTER` | — | Adds or removes a table pair; replication must be stopped. |
| `ADD HOST` / `DROP HOST` | Required choice for `ALTER` | — | Adds or removes a remote server; replication must be stopped. |
| `SET HOST` | Required choice for `ALTER` | First server | Makes the specified server current; replication must be stopped. |
| `SET ...` | Required choice for `ALTER` | — | Changes `RECOVERY`, `GAPLESS`, `GROUPING`, `DDL_REPLICATE`, `PARALLEL`, `OFFLINE` or `HOST`; the grammar accepts `SET MODE`, but the current implementation does not support it. |
| `FLUSH [WAIT s \| ALL [WAIT s] \| FROM XLOGFILE]` | Required choice for `ALTER` | — | Flushes the transfer queue; `FROM XLOGFILE` flushes log files and is valid only for consistent replication. |
| `TEMPORARY GET TABLE` | Required choice for `ALTER` | — | Retrieves the specified tables or partitions from a remote server. |
| `DELETE ITEM_REPLACE_HISTORY` | Required choice for `ALTER` | — | Deletes the replication item replacement history. |
| `DROP REPLICATION ...` | Required form | — | Drops the replication object. |

By default, the replication object name must be the same on both servers; for
local replication, the `LOCAL` option allows a different peer object name. Each
table is specified as a `FROM ... TO ...` pair; the table owner is mandatory and
tables are matched one to one. If a `PARTITION` is specified for a table, it must be
specified in both `FROM` and `TO`. Conflict handling, transfer direction and
recovery are described in [Replication](../../explanation/replication.md).

`START` continues from the last confirmed position and `QUICKSTART` starts at
the current position. `SYNC` synchronizes tables and starts transfer, while
`SYNC ONLY` only synchronizes without starting a sender thread. `STOP IMMEDIATE`
stops without waiting for accumulated changes to be applied, and `RESET`
removes saved metadata and resets XSN. `ADD HOST`, `DROP HOST` and `SET HOST`
are allowed only while replication is stopped; `SET HOST` selects the server to
which the sender connects after it starts.

### 11.2. Database links

A database link provides access to objects in a remote database:

```sql
CREATE [PUBLIC | PRIVATE] DATABASE LINK link_name
    [ CONNECT TO user IDENTIFIED BY password ]
    USING target;

ALTER DATABASE LINKER START;
ALTER DATABASE LINKER { STOP [FORCE] | DUMP };

DROP [PUBLIC | PRIVATE] DATABASE LINK link_name;
```


| Parameter | Required | Default | Description |
|---|---|---|---|
| `PUBLIC` / `PRIVATE` | Optional | `PRIVATE` | Makes the link available to all users or only to its owner. |
| `link_name` | Required | — | Database link name. |
| `CONNECT TO user IDENTIFIED BY password` | Optional | Connection without explicit credentials | Remote database credentials. |
| `USING target` | Required | — | Identifier of the remote database connection target (not a string literal). |
| `ALTER DATABASE LINKER START` | Required form | — | Starts the `AltiLinker` process. |
| `ALTER DATABASE LINKER STOP [FORCE]` | Required form | Without `FORCE` | Stops the process; `FORCE` terminates it forcefully. |
| `ALTER DATABASE LINKER DUMP` | Required form | — | Writes diagnostic information about the process. |
| `DROP [PUBLIC] DATABASE LINK ...` | Required form | — | Drops the link. |

`USING` specifies the identifier of the remote database connection target; a
string literal is not allowed here. A private link is available to its owner,
while a public link is available to all users. The
`AltiLinker` process is managed with the administrative statements
`ALTER DATABASE LINKER { START | STOP [FORCE] | DUMP }`.

### 11.3. Directories

A directory is a database object mapped to a file-system directory for PSM:

```sql
CREATE [OR REPLACE] DIRECTORY directory_name AS 'absolute_path';
DROP DIRECTORY directory_name;
```


| Parameter | Required | Default | Description |
|---|---|---|---|
| `OR REPLACE` | Optional | No | Replaces an existing directory object. |
| `directory_name` | Required | — | Directory object name. |
| `AS 'absolute_path'` | Required | — | Absolute file-system directory path. |
| `DROP DIRECTORY ...` | Required form | — | Drops the directory object. |

`CREATE DIRECTORY` does not create the file-system directory; it only registers
its path. The object is always owned by `SYS`; the creating user receives read
and write privileges with the grant option. The path must be absolute.

## 12. Metadata

Comments on tables and columns are set with `COMMENT`:

```sql
COMMENT ON TABLE [schema.]table IS 'text';
COMMENT ON COLUMN table.column IS 'text';
COMMENT ON COLUMN [schema.]table.column IS 'text';
```


| Parameter | Required | Default | Description |
|---|---|---|---|
| `TABLE` / `COLUMN` | Required choice | — | Object type being commented; comments on views are not supported. |
| `[schema.]object` | Required | Current user schema | Table or column name. |
| `IS 'text'` | Required | — | Text up to 4000 bytes; an empty string removes the comment. |

Comment text can contain up to 4000 bytes. An empty string (`''`) removes the
comment. Comments are stored in the system dictionary and exposed through
object metadata; they can be changed by the object owner, `SYS` or a user with
the `ALTER` privilege on the object.

## 13. Open questions

### 13.1. `ALTER DATAFILE ... ONLINE|OFFLINE`

The form

```sql
ALTER TABLESPACE tbs ALTER DATAFILE 'path' { ONLINE | OFFLINE };
```

is present in the grammar and is parsed, but at execution
`alterDataFileOnLineMode()` unconditionally returns `NotSupport` with the
message `DATAFILE ONLINE/OFFLINE`. The implementation comment says the mode
has been meaningless since Altibase 4 (BUG-11341). The form is therefore not
documented as working DDL; use `ALTER TABLESPACE ... { ONLINE | OFFLINE }` to
manage availability.

Open question: keep this form in the reference with an explicit “not
supported” note, or omit it entirely.

[Back to section](README.md) · [Home](../../README.md)
