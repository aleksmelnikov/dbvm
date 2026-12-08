[Back to section](README.md) · [Home](../README.md)

# Data storage

DBVM stores data at two levels: in memory and on disk. Disk storage is organized
through tablespaces, data files, pages, extents, and segments. Understanding this
hierarchy is necessary for estimating usage, file growth, object placement, and
recovery behavior.

In-memory tablespaces are described separately in
[In-memory tablespaces](memory-tablespaces.md). This document focuses on disk
storage.

## Contents

- [1. Storage levels](#1-storage-levels)
- [2. Tablespace types](#2-tablespace-types)
- [3. Data files](#3-data-files)
- [4. Pages](#4-pages)
- [5. Extents](#5-extents)
- [6. Segments](#6-segments)
- [7. Free space and PCTFREE/PCTUSED](#7-free-space-and-pctfreepctused)
- [8. Row storage](#8-row-storage)
- [9. LOB](#9-lob)
- [10. Undo and temporary data](#10-undo-and-temporary-data)
- [11. States and maintenance](#11-states-and-maintenance)
- [12. Monitoring](#12-monitoring)
- [13. Restrictions](#13-restrictions)
- [14. Related documents](#14-related-documents)

## 1. Storage levels

The disk storage hierarchy:

```text
Database
 └── Tablespace
      ├── Data file
      │    ├── File header
      │    └── Pages
      └── Segment
           ├── Extent
           └── Extent pages
```

A tablespace combines data files that hold object segments. A segment is a set of
extents allocated to a table, index, LOB, or service structure. An extent is a
contiguous range of pages. A page is the minimum unit of reading and writing.

Relationships:

- a data file belongs to one tablespace;
- a page has a fixed size and belongs to a file;
- an extent consists of consecutive pages;
- a segment consists of one or more extents;
- a table or index is stored in one or more segments.

## 2. Tablespace types

| Type | Placement | Purpose |
|---|---|---|
| System disk | Disk | Disk system data (`SYS_TBS_DISK_DATA`), undo and temporary spaces. |
| User disk | Disk | User tables and indexes. |
| Temporary | Disk | Intermediate query results and sort areas. |
| Undo | Disk | Previous row versions for rollback and MVCC. |
| In-memory | Memory | System catalog and tables stored entirely in memory. |
| Volatile | Memory | Temporary tables cleared on restart. |

The system disk spaces are `SYS_TBS_DISK_DATA`, `SYS_TBS_DISK_UNDO`, and
`SYS_TBS_DISK_TEMP`. The system catalog is kept in memory in `SYS_TBS_MEM_DIC`.
User spaces are created with `CREATE DISK TABLESPACE`,
`CREATE TEMPORARY TABLESPACE`, and `CREATE VOLATILE TABLESPACE`.

## 3. Data files

A disk tablespace consists of data files. A file is specified when the
tablespace is created:

```sql
CREATE DISK TABLESPACE app_data
    DATAFILE '/data/app_data01.dbf' SIZE 1G
    AUTOEXTEND ON NEXT 256M MAXSIZE 8G
    EXTENTSIZE 1M
    SEGMENT MANAGEMENT AUTO;
```

A data file has a service header and a page area. The header stores the storage
manager version, creation and redo LSNs, a flag indicating whether redo must be
reapplied, and information for incremental backup. The header lets the server
validate the file at startup and determine the point from which redo must be
applied.

A file can grow automatically:

- `AUTOEXTEND ON NEXT n` sets the growth step;
- `MAXSIZE` limits the file size;
- `ALTER TABLESPACE ... ALTER DATAFILE ... AUTOEXTEND` changes the settings;
- `ALTER TABLESPACE ... ADD DATAFILE` adds a file to the tablespace.

Data files are addressed by a tablespace identifier and a file identifier. The
current file state is shown by `V$DATAFILES` and `V$FILESTAT`.

## 4. Pages

A page is the minimum I/O unit. Its size is fixed for the database. A page
contains a header and a data area. The `sdpPhyPageHdr` header stores:

- buffer frame service fields;
- total and available free space;
- logical header size and change-layer (CTL) size;
- free-space boundaries;
- page type;
- page state: free, insertable, or full;
- `PageID` and consistency flag;
- links to neighboring pages in a list;
- table `OID` and index identifier;
- page sequence number.

The page type determines its purpose: table data, B-tree or R-tree index, undo,
TSS, LOB, segment header, extent directory, or free-space bitmap. Service pages
of a segment and extents do not store user rows.

Pages are read into the buffer pool and modified in memory. When written to
disk, redo logging and double write are used; see
[Architecture](architecture.md#55-buffer-pool).

## 5. Extents

An extent is a contiguous set of pages allocated to a segment as one unit of
space. The extent size is set when the tablespace is created with `EXTENTSIZE`
and is the same for all extents of that tablespace.

An extent is described by its first and last pages and by service pages:

- extent header;
- extent directory;
- free-page bitmaps.

Each extent has a state: free, full, insertable, or no insertable space.
Free extents are combined into a tablespace list; when needed, a segment obtains
a new extent from it.

Extent allocation is bitmap-based. This makes it possible to find free pages
quickly and reduces fragmentation compared with searching a chain of free pages.

## 6. Segments

A segment is a set of extents belonging to one object. Segment types:

| Type | Purpose |
|---|---|
| `TABLE` | Table rows. |
| `INDEX` | Index pages. |
| `LOB` | LOB data and indexes. |
| `UNDO` | Undo records for rollback and MVCC. |
| `TSS` | Transaction status slots. |
| `DWB` | Double write buffer segment. |
| `SYSTEM` | Database service segments. |

A segment has a descriptor and a header that stores the type, state, extent
size, formatted page count, first and last extents, HWM (High Water Mark)
boundary, and the list of allocated extents. Pages below the HWM belong to the
used part of the segment; pages above the HWM have not yet been allocated for
data.

A segment maintains a list of extents and pages for sequential reads. A table
and an index use separate segments; a partitioned table uses segments of its
partitions.

### 6.1. Segment management

`SEGMENT MANAGEMENT` sets the free-space management method:

| Mode | Internal scheme | Features |
|---|---|---|
| `AUTO` | TMS (tree-list), `SDP_PAGE_TMS_*` pages | Free extents and pages are found through a tree using LF/IT/RT bitmaps. Default for user disk tablespaces; temporary spaces default to `MANUAL` (FMS), undo to CIRCULARLIST (CMS). |
| `MANUAL` | FMS (free-list), `SDP_PAGE_FMS_*` pages | Free extents are kept in a list; behavior is closer to classic free-list management. |

The mode determines the page type of the segment header and extent directory;
the format of rows and data pages (`SDP_PAGE_DATA`) does not change.

## 7. Free space and PCTFREE/PCTUSED

When inserting rows, the server looks for a page with enough space. Threshold
values are set when a disk table is created:

- `PCTFREE` — the share of a page reserved for future row updates;
- `PCTUSED` — the threshold below which a page becomes available for inserts
  again.

The storage attributes also include `INITRANS` and `MAXTRANS`, the initial and
maximum number of CTS slots reserved on a page. In the data dictionary these
correspond to the `INIT_TRANS` and `MAX_TRANS` columns.

A page can be in one of these states:

- free;
- insertable;
- full but with space for updates;
- completely full.

During an update, a row may not fit on its original page. The server then moves
the record or creates an additional row piece. For disk tables, the previous
image is stored in undo; for memory tables, it remains in the table.

## 8. Row storage

A row on a disk page is represented by slots and row pieces. A slot describes
the record and points to its data; variable-length pieces may be stored
separately. Large values use LOB segments.

Data pages have the `SDP_PAGE_DATA` type; rows are stored in slots, and variable
parts of a record are stored in separate row pieces (`row piece`). Index pages
have their own B-tree or R-tree format and do not contain table rows.

When a row changes, a disk table uses in-place MVCC where possible: the new
version is written in place of the old one, and the previous image is stored in
undo. If in-place update is not possible — for example, an X lock could not be
acquired during lock escalation — the regular update path with a new row version
is used. A TSS/CTS reference and the undo chain let a transaction find the
version visible to its snapshot. The mechanism is described in
[MVCC and transactions](mvcc.md).

## 9. LOB

`BLOB` and `CLOB` values are stored separately from the regular row. The row
keeps a locator — an identifier by which the server finds the LOB data. A LOB
value is placed in a LOB segment consisting of data pages and index pages.

LOB has its own storage parameters:

```sql
LOB (doc) STORE AS (
    TABLESPACE app_lob
    LOGGING
    BUFFER
);
```

A LOB can be placed in a separate tablespace, with logging enabled or disabled,
and with or without buffering. LOB pages do not participate in the usual
before-image comparison during replication conflict resolution; they use their
own read and write operations.

## 10. Undo and temporary data

Undo space stores previous row images for disk tables. It is used for
transaction rollback and for reading versions under MVCC. Undo segments consist
of extents, like table segments, and are accounted for separately.

Temporary space stores intermediate query results, sort areas, and temporary
objects. Temporary files do not need recovery after a failure: the contents of
temporary space are not part of the durable database state.

Undo space is system-owned; temporary spaces can be system-owned
(`SYS_TBS_DISK_TEMP`) or user-created (`CREATE TEMPORARY TABLESPACE`). Their size and growth are
configured at creation and can be changed later; for undo, free space must be
monitored because long transactions delay reuse of undo segments.

## 11. States and maintenance

The main tablespace states are:

- `ONLINE` — available for regular operations;
- `OFFLINE` — objects are unavailable and the tablespace is skipped by
  checkpoints;
- `DISCARDED` — marked as discarded in the `CONTROL` phase;
- `DROPPED` — being dropped or already dropped.

Internal states also include `BACKUP`, `INCONSISTENT`, `CREATING`, `DROPPING`,
`DROP_PENDING`, `SWITCHING_TO_OFFLINE`, `SWITCHING_TO_ONLINE`, and `BLOCK_BACKUP`.

Main operations:

| Operation | Purpose |
|---|---|
| `ALTER TABLESPACE ... ADD DATAFILE` | Add a file. |
| `ALTER TABLESPACE ... RENAME DATAFILE` | Rename or move a file. |
| `ALTER TABLESPACE ... ALTER DATAFILE ... SIZE` | Change the file size. |
| `ALTER TABLESPACE ... ALTER DATAFILE ... AUTOEXTEND` | Configure automatic growth. |
| `ALTER TABLESPACE ... ONLINE/OFFLINE` | Change tablespace availability. |
| `ALTER TABLESPACE ... DISCARD` | Mark the tablespace as discarded in the `CONTROL` phase. |
| `DROP TABLESPACE ... INCLUDING CONTENTS AND DATAFILES` | Drop the tablespace, objects, and files. |

Before deleting or moving files, make sure the tablespace is not used by active
transactions and that the files are not needed for recovery.

## 12. Monitoring

| View | What it shows |
|---|---|
| `V$TABLESPACES` | Identifier, name, type, state, page size, file and page counts, allocated pages. |
| `V$DATAFILES` | Data files, sizes, autoextend, LSNs, and state. |
| `V$SEGMENT` | Disk table and index segments, their type, state, and extent count. |
| `V$FILESTAT` | I/O statistics for data files. |
| `V$USAGE` | Used and free space per object after statistics collection. |

Example:

```sql
SELECT ID, NAME, TYPE, STATE, DATAFILE_COUNT,
       TOTAL_PAGE_COUNT, ALLOCATED_PAGE_COUNT
FROM V$TABLESPACES;

SELECT SPACE_ID, SEGMENT_PID, SEGMENT_TYPE,
       SEGMENT_STATE, EXTENT_TOTAL_COUNT
FROM V$SEGMENT;
```

## 13. Restrictions

- The extent size is fixed when the tablespace is created and cannot be changed
  for existing extents.
- A data file belongs to one tablespace; `RENAME DATAFILE` and `ALTER DATAFILE`
  change the path and size within that tablespace, and moving a file to another
  tablespace is not supported.
- File growth is limited by `MAXSIZE` and available disk space.
- Deleting a file manually without `DROP TABLESPACE` or `ALTER TABLESPACE` can
  make the tablespace unavailable.
- Temporary and undo spaces do not replace backup.
- Estimating free space per object requires statistics collection.

## 14. Related documents

- [Architecture](architecture.md#5-memory-and-storage) — where storage fits in
  the server model.
- [In-memory tablespaces](memory-tablespaces.md) — memory pages and checkpoint
  images.
- [MVCC and transactions](mvcc.md) — undo, row versions, and visibility.
- [Backup and recovery](backup-recovery.md) — redo, checkpoints, and recovery.
- [Tablespaces](../reference/sql/ddl.md#3-tablespaces) — `CREATE`, `ALTER`, and
  `DROP` syntax.
- [Data dictionary](../reference/data-dictionary.md) — `V$TABLESPACES`,
  `V$DATAFILES`, `V$SEGMENT`, and `V$FILESTAT`.
- [Configuration](../reference/configuration.md) — file, extent, and autoextend
  parameters.

[Back to section](README.md) · [Home](../README.md)
