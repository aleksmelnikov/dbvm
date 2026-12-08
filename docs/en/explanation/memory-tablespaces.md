[Back to section](README.md) · [Home](../README.md)

# In-memory tablespaces

An in-memory tablespace stores tables and indexes in the address space of the
server process. Disk is not the primary storage: it holds checkpoint images
from which the tablespace is restored after a restart. Thus, “in-memory” does
not mean data loss on an orderly restart: changes are protected by the redo log
and checkpoint images.

Memory provides the lowest access latency, but its capacity is limited. Unlike
disk tablespaces, memory pages do not go through the buffer pool: they are
already in memory. The allocation unit is a page; unlike a disk tablespace,
there are no extents or segments.

## Contents

- [1. Purpose](#1-purpose)
- [2. Tablespace types](#2-tablespace-types)
- [3. Address space and pages](#3-address-space-and-pages)
- [4. Page placement and growth](#4-page-placement-and-growth)
- [5. Rows and MVCC](#5-rows-and-mvcc)
- [6. Checkpoint images](#6-checkpoint-images)
- [7. Recovery](#7-recovery)
- [8. Creation and changes](#8-creation-and-changes)
- [9. Volatile spaces](#9-volatile-spaces)
- [10. Monitoring](#10-monitoring)
- [11. Restrictions](#11-restrictions)
- [12. Related documents](#12-related-documents)

## 1. Purpose

In-memory tablespaces are intended for tables that need fast access with
minimal latency. A table is placed entirely in the server process memory, and a
consistent image of it is periodically written to disk.

Main properties:

- table and index data resides in memory;
- pages have a fixed size and are addressed by `PageID`;
- the tablespace grows in expand chunks;
- durability is provided by the redo log and checkpoint images;
- after an abnormal termination, the state is restored from an image and the
  log.

An in-memory tablespace does not replace backup. A checkpoint image is needed
to restore the tablespace after a restart, while a backup stores the state of
the database at a chosen point in time.

## 2. Tablespace types

| Type | Purpose | Disk persistence |
|---|---|---|
| `CREATE MEMORY TABLESPACE` | Persistent tables and indexes in memory | Checkpoint images and redo |
| `CREATE VOLATILE TABLESPACE` | Temporary tables | Not persisted; cleared on restart |
| System memory spaces | System dictionary and system data | Checkpoint images and redo |

The system memory spaces are `SYS_TBS_MEM_DIC` (system dictionary) and
`SYS_TBS_MEM_DATA` (system data). User memory spaces are created with
`CREATE MEMORY TABLESPACE`.

Volatile spaces also reside in memory, but they serve temporary tables and are
not included in checkpoints. Their contents are lost when the server restarts.

## 3. Address space and pages

### 3.1. Membase

The tablespace memory starts with the service Membase page with `PageID = 0`.
It stores general information about the tablespace:

- database name, version, character sets, and signatures;
- page count per checkpoint image file and file count;
- allocated page count (`mAllocPersPageCount`); current size is derived from it;
- expand chunk size and the number of allocated chunks;
- heads of the free page lists;
- system SCN.

Membase is added to the data pages and is saved together with them. When the
tablespace grows, Membase is updated and also included in the checkpoint image.

### 3.2. Pages and slots

Data is stored in fixed-size pages. A page header contains:

- its own `PageID`;
- the `PageID` of the previous and next page in a list;
- the page type: fixed or variable;
- the `OID` of the table that owns the page;
- the identifier of the allocated page list (`AllocListID`).

Rows are placed in slots. A slot header stores:

- the creation `SCN` of the version;
- the visibility limit `SCN`, which is also used for row locking;
- the position of the next version in the chain (`OID`);
- the `OID` of the variable part of the row.

Fixed pages store rows of a fixed format; variable pages store variable parts
of rows. A table can use both page types; they belong to different lists.

A free page is described by an `smpFreePageHeader`. It stores the free page
list number, size class, free slot boundaries, links to neighboring pages, and
the page mutex.

### 3.3. Page lists

Each table has allocated page lists: separate lists for fixed and variable
pages. A list stores the page count, head, tail, and mutex. Full table scans use
a separate scan list with a head, tail, and mutex.

Free pages of a tablespace are collected into several free page lists. Multiple
lists reduce contention when different transactions allocate pages at the same
time. Page reservations also exist: a transaction can obtain several pages
without repeatedly acquiring the list mutex. Each transaction also has private
free-page lists, and freed slots are processed after `COMMIT`.

## 4. Page placement and growth

The initial tablespace size is specified by `SIZE`. It defines the number of
data pages; the service Membase page is added to them. The size must be a
multiple of the expand chunk size; otherwise `CREATE MEMORY TABLESPACE` fails
with `ERR-110EE` (`smERR_ABORT_TBSInitSizeNotAlignedToChunkSize`).

When free pages are exhausted, the server allocates a new expand chunk. The
chunk size is set by `EXPAND_CHUNK_PAGE_COUNT` (128 pages by default). The new
chunk adds pages to the free page lists; Free List Info (FLI) pages maintain the
free page chains.

Tablespace growth is limited by:

- `MAXSIZE` in the tablespace definition;
- the global `MEM_MAX_DB_SIZE` for the memory database.

When a limit is exceeded, the server returns `ERR-11049`
(`smERR_ABORT_TooManyPage`) or `ERR-110F0`
(`smERR_ABORT_UNABLE_TO_EXTEND_CHUNK_MORE_THAN_MEM_MAX_DB_SIZE`).

`AUTOEXTEND NEXT` and `MAXSIZE` control automatic growth. If `NEXT` is not
specified, the growth step equals the expand chunk. Memory tablespaces allow
`MAXSIZE UNLIMITED`, but the global `MEM_MAX_DB_SIZE` limit still applies.

## 5. Rows and MVCC

Memory tables use out-place MVCC. An update creates a new version while the
previous version remains in the table. Versions are linked in a chain, and a
transaction reads the version visible to its snapshot.

The slot creation `SCN` and visibility limit `SCN` determine when a version
appeared and when it stopped being current. Row locking is also reflected in
the limit `SCN`: while a transaction holds a row, other transactions see the
lock and wait or receive a conflict.

After commit, old versions become unnecessary when active transactions no
longer see them. The garbage collector (`Ager`) removes such versions. While a
transaction is active, the collector cannot remove versions that may be needed
for reads or rollback. Long transactions therefore increase the memory used by
tables.

Unlike disk tables, memory tables do not write previous versions to an undo
space: the versions remain in the table until cleanup. Rollback uses these
versions, not a separate undo segment.

## 6. Checkpoint images

A memory tablespace maintains two checkpoint image sets: `0` and `1`
(ping-pong). One set is the current stable set; the other is used for the next
checkpoint. Image files are named `<tablespace>-<0|1>-<fileNo>`.

During a checkpoint:

1. The dirty page manager collects modified pages of the tablespace.
2. The pages are flushed to the next stable image set. Before a page is
   written, the redo log must be synchronized — the WAL requirement.
3. The image files are synchronized to disk.
4. The current set is switched to the new one, and the current set number is
   written to the log anchor.
5. The previous set remains on disk until the next checkpoint.

If the server terminates abnormally during a checkpoint, the previous stable set
remains intact. On startup, the server uses it and applies redo records
accumulated after the checkpoint started.

The image file header contains the tablespace identifier, storage manager
version, redo LSN, create LSN, and information for incremental backup. The
server uses this data to validate the image and determine the point from which
the log must be applied.

A checkpoint image is not a backup: it stores only the tablespace state at the
checkpoint and is overwritten continuously.

## 7. Recovery

During startup, in the `META` phase, the server loads the current stable image
of the memory tablespace, applies redo records from the position stored in the
log anchor, and rolls back incomplete transactions according to MVCC rules.

If the image is damaged or lost, media recovery is used: the server can restore
the tablespace from available images and the log. A lost image is recreated with
`ALTER DATABASE CREATE CHECKPOINT IMAGE 'image_name'` in the `CONTROL` phase
before the database is opened.

The recovery state of a tablespace is shown in `V$MEM_TABLESPACES`
(`RESTORE_TYPE`): `DYNAMIC` — memory is allocated dynamically, `SHM_CREATE` — the
tablespace was created in shared memory, `SHM_ATTACH` — attached to existing
shared memory, `NOT_RESTORED_YET` — recovery has not run yet, `NONE` — no type is
defined. The shared memory key is shown in `SPACE_SHM_KEY`.

After recovery completes, the tablespace is ready for service, and its pages are
available to regular queries. In-memory table indexes are built again: no
ready-made index structures are stored on disk.

## 8. Creation and changes

Main `CREATE MEMORY TABLESPACE` parameters:

| Parameter | Purpose |
|---|---|
| `SIZE n` | Initial tablespace size; must be a multiple of the expand chunk. |
| `AUTOEXTEND ON NEXT n` | Add pages automatically when the tablespace fills. |
| `MAXSIZE n` / `UNLIMITED` | Limit the maximum tablespace size. |
| `CHECKPOINT PATH 'path'` | Checkpoint image directory; several paths can be specified. |
| `SPLIT EACH n` | Size of one checkpoint image file; must be a multiple of the expand chunk. |
| `ONLINE` / `OFFLINE` | Initial tablespace state. |
| `COMPRESSED LOGGING` | Compress the redo log of the tablespace. |

If `CHECKPOINT PATH` is omitted, `MEM_DB_DIR` is used. If `SPLIT EACH` is
omitted, `DEFAULT_MEM_DB_FILE_SIZE` is used. The checkpoint image size and the
initial tablespace size are checked against the expand chunk; a violation for
`SPLIT EACH` returns `ERR-110EA`
(`smERR_ABORT_SplitSizeNotAlignedToChunkSize`).

`ALTER TABLESPACE` changes `AUTOEXTEND` parameters, checkpoint image
directories, and the `ONLINE`/`OFFLINE` state. An `OFFLINE` tablespace is
unavailable to objects and is excluded from checkpoints and recovery.
`DROP TABLESPACE` removes the
tablespace and its checkpoint images; when `INCLUDING CONTENTS AND DATAFILES` is
specified, data files are removed too.

## 9. Volatile spaces

A volatile tablespace is an in-memory tablespace for temporary tables. It is
created with `CREATE VOLATILE TABLESPACE` and has no checkpoint images. Its
contents are cleared when the server restarts, so a volatile tablespace is not
suitable for persistent data.

Temporary tables are created with the `CREATE [GLOBAL] TEMPORARY TABLE`
statement. The `ON COMMIT` clause determines whether rows are deleted on
`COMMIT`/`ROLLBACK` or preserved until the end of the session. Volatile
tablespaces have their own free page lists and automatic growth, similar to
memory tablespaces.

## 10. Monitoring

Main views:

| View | What it shows |
|---|---|
| `V$MEM_TABLESPACES` | Tablespace identifier, name and state, shared memory key, autoextend mode, current and maximum size, allocated and free page counts, current image set. |
| `V$MEM_TABLESPACE_CHECKPOINT_PATHS` | Checkpoint image directories. |
| `V$MEM_TABLESPACE_STATUS_DESC` | Descriptions of `SPACE_STATUS` values. |
| `V$VOL_TABLESPACES` | Sizes and state of volatile tablespaces. |

Example:

```sql
SELECT SPACE_ID, SPACE_NAME, SPACE_STATUS,
       CURRENT_SIZE, MAXSIZE,
       ALLOC_PAGE_COUNT, FREE_PAGE_COUNT, CURRENT_DB
FROM V$MEM_TABLESPACES;

SELECT SPACE_ID, CHECKPOINT_PATH
FROM V$MEM_TABLESPACE_CHECKPOINT_PATHS;
```

`CURRENT_DB` shows which checkpoint image set (`0` or `1`) is currently stable.
`ALLOC_PAGE_COUNT` and `FREE_PAGE_COUNT` help estimate tablespace usage and
whether `MAXSIZE` or server memory should be increased.

## 11. Restrictions

- The memory database size is limited by `MEM_MAX_DB_SIZE` and available server
  memory.
- The initial size and checkpoint image file size must be multiples of the
  expand chunk.
- Long transactions delay cleanup of old versions and increase memory usage.
- Checkpoint images require disk space; if the directory fills up, the
  checkpoint cannot complete.
- A checkpoint image does not replace backup.
- An `OFFLINE` tablespace is excluded from checkpoints and recovery.
- Volatile tablespaces are cleared on restart and are not suitable for
  persistent data.

## 12. Related documents

- [Architecture](architecture.md#5-memory-and-storage) — where memory and
  tablespaces fit in the server model.
- [Data storage](storage.md) — pages, files, and tablespaces.
- [MVCC and transactions](mvcc.md) — row versions and cleanup.
- [Backup and recovery](backup-recovery.md) — redo, checkpoints, and recovery.
- [Tablespaces](../reference/sql/ddl.md#3-tablespaces) — `CREATE`, `ALTER`, and
  `DROP` syntax.
- [Data dictionary](../reference/data-dictionary.md#68-disk-and-tablespaces) —
  `V$MEM_TABLESPACES` and `V$VOL_TABLESPACES`.
- [Configuration](../reference/configuration.md) — `MEM_MAX_DB_SIZE`,
  `EXPAND_CHUNK_PAGE_COUNT`, `DEFAULT_MEM_DB_FILE_SIZE`, and other parameters.

[Back to section](README.md) · [Home](../README.md)
