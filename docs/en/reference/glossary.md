[Back to section](README.md) · [Home](../README.md)

# Glossary

Terms used throughout the DBVM documentation. Each entry gives a short
definition and, where possible, a link to a detailed description.

## Index

| Term | Russian | Summary |
|---|---|---|
| [Aexport](#aexport) | Aexport | Logical structure and data export utility. |
| [AltiComp](#alticomp) | AltiComp | Compares and synchronizes data in two databases. |
| [AltiLinker](#altilinker) | AltiLinker | Process that serves database link connections. |
| [AltiProfile](#altiprofile) | AltiProfile | Server profile analysis utility. |
| [Applier](#applier) | Applier | Replication thread that applies changes. |
| [Archive log](#archive-log) | Archive log | Archived copy of the redo log. |
| [Audit](#audit) | Audit | Logging of user operations. |
| [Autonomous transaction](#autonomous-transaction) | Autonomous transaction | PSM block running in a separate transaction. |
| [Backup](#backup) | Backup | Copy of a database or tablespace for recovery. |
| [Backup file](#backup-file) | Backup file | File created by backup. |
| [B-tree](#b-tree) | B-дерево | Default index type; speeds up search and constraint checks. |
| [Buffer pool](#buffer-pool) | Buffer pool | In-memory cache of disk pages. |
| [Bulk collect](#bulk-collect) | Bulk collect | PSM bulk fetch into an array. |
| [Checkpoint](#checkpoint) | Checkpoint | Flushes modified pages and service information to disk. |
| [Checkpoint image](#checkpoint-image) | Checkpoint image | On-disk image file of a memory tablespace. |
| [Checkpoint path](#checkpoint-path) | Checkpoint path | Directory for checkpoint image files. |
| [Commit](#commit) | Commit | Transaction commit. |
| [Constraint](#constraint) | Constraint | Column or table integrity rule. |
| [Coordinator](#coordinator) | Координатор | Sharding node that accepts client requests. |
| [Cursor](#cursor) | Cursor | PSM cursor for row-by-row result processing. |
| [Database](#database) | Database | Database and its objects. |
| [Database link](#database-link) | Database link | Reference to objects in a remote database. |
| [Data dictionary](#data-dictionary) | Data dictionary | System metadata and views. |
| [Datafile](#datafile) | Datafile | Data file of a disk tablespace. |
| [Data node](#data-node) | Узел данных | Sharding node that stores data. |
| [DCL](#dcl) | DCL | Access control and transaction statements. |
| [DDL](#ddl) | DDL | Data definition statements. |
| [Deadlock](#deadlock) | Deadlock | Mutual lock wait between transactions. |
| [Direct key index](#direct-key-index) | Direct key index | Index that stores the key value in its nodes. |
| [Disk tablespace](#disk-tablespace) | Disk tablespace | Tablespace stored on disk. |
| [DML](#dml) | DML | Data manipulation statements. |
| [Double write buffer](#double-write-buffer) | Double write buffer | Protective page-write area. |
| [Error code](#error-code) | Error code | Numeric error identifier and message. |
| [Exception](#exception) | Exception | PSM exception. |
| [Extent](#extent) | Extent | Contiguous group of pages allocated to a segment. |
| [Foreign key](#foreign-key) | Foreign key | Referential constraint. |
| [Function](#function) | Функция | PSM subprogram that returns a value. |
| [Geometry](#geometry) | Geometry | Two-dimensional spatial data type. |
| [iLoader](#iloader) | iLoader | Bulk data load and unload utility. |
| [Index](#index) | Index | Structure that speeds up search and constraint checks. |
| [Isolation level](#isolation-level) | Isolation level | Transaction isolation level. |
| [iSQL](#isql) | iSQL | SQL command processor. |
| [Job](#job) | Job | Scheduler task that runs a stored procedure. |
| [LOB](#lob) | LOB | Large object: `BLOB` or `CLOB`. |
| [Lock](#lock) | Lock | Object or row lock. |
| [Log anchor](#log-anchor) | Log anchor | Service files with information about logs and files. |
| [Log file](#log-file) | Log file | Redo log file. |
| [Materialized view](#materialized-view) | Materialized view | View that stores a query result. |
| [Memory database](#memory-database) | Memory database | Database with data in memory. |
| [Memory tablespace](#memory-tablespace) | Memory tablespace | Tablespace for in-memory tables. |
| [MVCC](#mvcc) | MVCC | Multi-version concurrency control. |
| [NLS](#nls) | NLS | National language support. |
| [Optimizer](#optimizer) | Optimizer | Query plan selection component. |
| [Package](#package) | Пакет | PSM specification and body grouping subprograms. |
| [Page](#page) | Page | Unit of data storage in a tablespace. |
| [Partition](#partition) | Partition | Table or index partition. |
| [Plan](#plan) | Plan | Query execution plan. |
| [Primary key](#primary-key) | Primary key | Primary key constraint. |
| [Privilege](#privilege) | Привилегия | Right to perform an operation or access an object. |
| [Procedure](#procedure) | Процедура | PSM subprogram that returns no value. |
| [PSM](#psm) | PSM | Stored procedures, functions, packages and triggers. |
| [Queue](#queue) | Queue | Message queue with `ENQUEUE`/`DEQUEUE` operations. |
| [Receiver](#receiver) | Receiver | Replication thread that receives the log. |
| [Recovery](#recovery) | Recovery | Database recovery by applying logs. |
| [Redo log](#redo-log) | Redo log | Change log used for recovery after a failure. |
| [Replication](#replication) | Replication | Transfer of changes between servers. |
| [Restore](#restore) | Restore | Restore from a backup. |
| [Role](#role) | Role | Named set of privileges. |
| [Rollback](#rollback) | Rollback | Transaction rollback. |
| [Row](#row) | Row | Table row. |
| [R-tree](#r-tree) | R-дерево | Spatial index over minimum bounding rectangles. |
| [Savepoint](#savepoint) | Savepoint | Partial rollback point inside a transaction. |
| [Schema](#schema) | Schema | User object namespace. |
| [SCN](#scn) | SCN | System change number used for consistency and recovery. |
| [Segment](#segment) | Segment | Set of extents belonging to one object. |
| [Sender](#sender) | Sender | Replication thread that sends the log. |
| [Sequence](#sequence) | Sequence | Numeric value generator. |
| [Session](#session) | Session | Database connection session. |
| [Shard](#shard) | Shard | Component of a distributed configuration. |
| [Shard key](#shard-key) | Shard key | Key used to distribute rows across nodes. |
| [Shared memory](#shared-memory) | Shared memory | Shared memory of server processes. |
| [Snapshot](#snapshot) | Snapshot | Consistent data snapshot. |
| [SQLCODE](#sqlcode) | SQLCODE | Current PSM exception code. |
| [SQLERRM](#sqlerrm) | SQLERRM | Current PSM exception message. |
| [SRID](#srid) | SRID | Spatial reference identifier. |
| [Startup phase](#startup-phase) | Startup phase | Database startup phase. |
| [Synonym](#synonym) | Synonym | Alternative name for an object. |
| [Tablespace](#tablespace) | Tablespace | Container for object segments. |
| [Tempfile](#tempfile) | Tempfile | File of a temporary tablespace. |
| [Temporary tablespace](#temporary-tablespace) | Temporary tablespace | Tablespace for intermediate query results. |
| [Transaction](#transaction) | Transaction | Logical unit of work. |
| [Trigger](#trigger) | Trigger | PSM block fired by table changes. |
| [Typeset](#typeset) | Typeset | Named set of PSM types. |
| [Undo](#undo) | Undo | Data used for rollback and multi-version reads. |
| [Unique key](#unique-key) | Unique key | Unique key constraint. |
| [User](#user) | User | Database account. |
| [View](#view) | View | Query-based view. |
| [Volatile tablespace](#volatile-tablespace) | Volatile tablespace | Memory area for temporary tables, cleared on restart. |
| [WKB / EWKB](#wkb--ewkb) | WKB / EWKB | Binary spatial data formats. |
| [WKT / EWKT](#wkt--ewkt) | WKT / EWKT | Text spatial data formats. |

## Terms

### Aexport

Aexport — a utility for transferring the logical structure and data between
DBVM databases. It generates SQL scripts for objects, shell scripts and
iLoader scripts for data export and import.

See: [aexport](utilities/aexport.md).

### AltiComp

AltiComp — a utility that compares data in two databases by table and
synchronizes it. It requires identical table structures and a primary key.

See: [altiComp](utilities/alti-comp.md).

### AltiLinker

AltiLinker — the process that serves database link connections between
servers. It is controlled with `ALTER DATABASE LINKER`.

See: [Database links](sql/ddl.md#112-database-links).

### AltiProfile

AltiProfile — a utility that converts `.prof` profiles to text and builds
statistics for executed queries.

See: [altiProfile](utilities/alti-profile.md).

### Applier

Applier — replication thread that applies received changes to tables.

See: [Replication](sql/ddl.md#111-replication).

### Archive log

Archive log — a saved copy of the redo log used for recovery after a media
failure. It is created in `ARCHIVELOG` mode.

See: [Logs](sql/ddl.md#25-logs).

### Audit

Audit — logging of selected user operations. It is enabled and disabled with
`AUDIT` and `NOAUDIT`.

See: [DCL](sql/dcl.md).

### Autonomous transaction

Autonomous transaction — a PSM block executed in a separate transaction with
`PRAGMA AUTONOMOUS_TRANSACTION`. In the verified sharded build this construct
is rejected with `ERR-E1065`.

See: [PSM](sql/psm.md).

### Backup

Backup — a copy of a database, tablespace or individual files used for
recovery. Full and incremental backups are created with
`ALTER DATABASE BACKUP`.

See: [Altering a database](sql/ddl.md#12-altering-a-database).

### Backup file

Backup file — a file created by a full or incremental backup. Its directory
and movement are managed with `ALTER DATABASE`.

See: [Backup files](sql/ddl.md#27-backup-files).

### B-tree

B-tree — a balanced index with ordered keys that supports range search. It is
the default index type for ordinary columns; spatial data uses an R-tree.

See: [Indexes](sql/ddl.md#5-indexes).

### Buffer pool

Buffer pool — a memory area that caches disk pages. It reduces physical reads
and is controlled by server properties.

See: [Configuration](configuration.md).

### Bulk collect

Bulk collect (`BULK COLLECT INTO`) — a PSM construct that fetches several rows
into an associative array in one call.

See: [PSM](sql/psm.md).

### Checkpoint

Checkpoint — the operation that flushes modified pages and service information
to disk. It reduces recovery time after a failure and fixes a consistent
database state.

See also: [SCN](#scn), [Redo log](#redo-log).

### Checkpoint image

Checkpoint image — an on-disk file that stores the state of a memory
tablespace. Directories for these files are set with `CHECKPOINT PATH`; a lost
image is recreated with `ALTER DATABASE CREATE CHECKPOINT IMAGE`.

See: [Files](sql/ddl.md#2-files).

### Checkpoint path

Checkpoint path — a directory where a memory tablespace stores checkpoint
image files. Directories are set at tablespace creation and changed with
`ALTER TABLESPACE`.

See: [Checkpoint images](sql/ddl.md#24-checkpoint-images-of-memory-tablespaces).

### Commit

Commit (`COMMIT`) — fixes all changes of the current transaction. After the
commit, the changes become visible to other transactions.

See: [DCL](sql/dcl.md).

### Constraint

Constraint — an integrity rule for a column or table: `NOT NULL`, `UNIQUE`,
`PRIMARY KEY`, `FOREIGN KEY`, `CHECK`.

See: [Column constraints](sql/ddl.md#42-column-constraints).

### Coordinator

Coordinator — a node of a sharded configuration that accepts client requests,
parses them and routes them to data nodes.

See: [Sharding](../explanation/architecture.md#49-sharding).

### Cursor

Cursor — a PSM object that opens a query result and processes it row by row
with `OPEN`, `FETCH` and `CLOSE`.

See: [PSM](sql/psm.md).

### Database

Database — the set of tablespaces, schema objects and system metadata managed
by one server.

See: [Databases](sql/ddl.md#1-databases).

### Database link

Database link — an object that allows access to tables and other objects in a
remote database. It can be private or public; the `AltiLinker` process manages
the connection.

See: [Database links](sql/ddl.md#112-database-links).

### Data dictionary

Data dictionary — system tables and views that store descriptions of database
objects.

See: [Data dictionary](data-dictionary.md).

### Datafile

Datafile — a file in which a disk tablespace stores data pages. It is added,
renamed and resized with `ALTER TABLESPACE`; a lost file is recreated with
`ALTER DATABASE CREATE DATAFILE`.

See: [Files](sql/ddl.md#2-files).

### Data node

Data node — a node of a sharded configuration that stores sharded tables and
executes local operations.

See: [Sharding](../explanation/architecture.md#49-sharding).

### DCL

DCL (Data Control Language) — statements that manage access, transactions and
sessions: `GRANT`, `REVOKE`, `COMMIT`, `ROLLBACK`, `ALTER SESSION`.

See: [DCL](sql/dcl.md).

### DDL

DDL (Data Definition Language) — statements that create, alter and drop schema
objects.

See: [DDL](sql/ddl.md).

### Deadlock

Deadlock — a situation in which transactions wait indefinitely for each
other's locks. The server detects it and rolls back one transaction.

See: [DCL](sql/dcl.md).

### Direct key index

Direct key index — an index whose nodes store the key value itself rather than
only a row reference. It is allowed only for memory tables, cannot be built on
compressed or encrypted columns and uses the first column of a composite key.

See: [Indexes](sql/ddl.md#5-indexes).

### Disk tablespace

Disk tablespace — a tablespace made of data files on disk. It stores disk
tables, indexes and LOB data.

See: [Tablespaces](sql/ddl.md#3-tablespaces).

### DML

DML (Data Manipulation Language) — statements that change data: `INSERT`,
`UPDATE`, `DELETE`, `MERGE`, `MOVE`, `ENQUEUE`, `DEQUEUE`.

See: [DML](sql/dml.md).

### Double write buffer

Double write buffer — an area where pages are written before being placed in
data files. It protects against a partially written page after a failure.

See: [Configuration](configuration.md).

### Error code

Error code — a numeric error identifier and its message. The complete list is
in the error code reference.

See: [Error codes](error-codes.md).

### Exception

Exception — a PSM error state that can be caught by an `EXCEPTION` block and
handled in `WHEN`.

See: [PSM](sql/psm.md).

### Extent

Extent — a contiguous group of pages allocated to a table, index or LOB
segment. The extent size is set when the tablespace is created and cannot be
changed afterwards.

See: [Tablespaces](sql/ddl.md#3-tablespaces).

### Foreign key

Foreign key — a constraint that links table columns to a primary or unique key
of another table.

See: [Column constraints](sql/ddl.md#42-column-constraints).

### Function

Function — a PSM subprogram that always returns a value and can be called in
SQL expressions.

See: [PSM](sql/psm.md).

### Geometry

Geometry (`GEOMETRY`) — a two-dimensional spatial data type. It supports
points, lines, polygons, multi-geometries and collections and is represented
in WKT, EWKT, WKB and EWKB.

See: [Spatial data](sql/spatial.md).

### iLoader

iLoader — a utility for bulk loading data into tables and unloading it into
files. It works with data files and format descriptions.

See: [iLoader](utilities/iloader.md).

### Index

Index — a structure that speeds up row search and constraint checks. The main
types are B-tree and R-tree.

See: [Indexes](sql/ddl.md#5-indexes).

### Isolation level

Isolation level — a rule that determines which changes of other transactions
are visible. It is set for a transaction or session.

See: [DCL](sql/dcl.md).

### iSQL

iSQL — an interactive command processor for connecting to the database,
executing SQL and administrative commands, and working with variables and
scripts.

See: [iSQL](utilities/isql.md).

### Job

Job — a scheduler entry that runs a stored procedure on a schedule. The
scheduler requires `JOB_SCHEDULER_ENABLE` and `JOB_THREAD_COUNT`.

See: [Jobs](sql/ddl.md#106-jobs).

### LOB

LOB (Large Object) — a large object; in DBVM the LOB types are `BLOB` and
`CLOB`. LOB data is stored separately from ordinary rows.

See: [Data types](sql/data-types.md).

### Lock

Lock — a mechanism that restricts concurrent access of transactions to a row,
table or other resource.

See: [DCL](sql/dcl.md).

### Log anchor

Log anchor — service files that store information about logs, data files and
checkpoint state. A log anchor copy is created with
`ALTER DATABASE BACKUP LOGANCHOR` and used during recovery.

See: [Files](sql/ddl.md#2-files).

### Log file

Log file — a redo log file that records transaction changes. The current file
is switched with `ALTER SYSTEM SWITCH LOGFILE`.

See: [Logs](sql/ddl.md#25-logs).

### Materialized view

Materialized view — a view that stores the query result. In DBVM it is
read-only; refresh is complete (`REFRESH COMPLETE`), while `FAST` refresh is not
supported.

See: [Views](sql/ddl.md#6-views).

### Memory database

Memory database — a configuration in which data is placed in memory
tablespaces while checkpoint images are saved to disk.

See: [Tablespaces](sql/ddl.md#3-tablespaces).

### Memory tablespace

Memory tablespace — a tablespace whose tables are kept in memory while
checkpoint images are saved to disk. Size and growth parameters are set at
creation time.

See: [Tablespaces](sql/ddl.md#3-tablespaces).

### MVCC

MVCC (Multi-Version Concurrency Control) — multi-version concurrency control.
In the base `READ COMMITTED` mode reads do not block writes; in `REPEATABLE
READ` and `SERIALIZABLE` read locks are held. For disk tables old row versions
are kept in undo, for memory tables — in the tables themselves.

See also: [SCN](#scn), [Undo](#undo).

### NLS

NLS (National Language Support) — support for national languages and
encodings: properties `NLS_COMP`, `NLS_NCHAR_CONV_EXCP`, `NLS_TERRITORY`;
client environment variable `ALTIBASE_NLS_USE`.

See: [Configuration](configuration.md).

### Optimizer

Optimizer — the component that selects a query execution plan based on
statistics and operation costs.

See: [SELECT](sql/select.md).

### Package

Package — a group of PSM types, variables, procedures and functions. It
consists of a specification and a body; the body contains the implementation
and optional initialization.

See: [PSM](sql/psm.md).

### Page

Page — the unit of data storage in a tablespace. An extent consists of several
pages; the page size is fixed by the server build and is not configurable.

See: [Tablespaces](sql/ddl.md#3-tablespaces).

### Partition

Partition — a part of a table or index that is stored and maintained
separately. Methods: `RANGE`, `HASH`, `LIST`, `RANGE_USING_HASH`.

See: [Partitioning](sql/ddl.md#44-partitioning).

### Plan

Plan — the sequence of operations chosen by the optimizer to execute a query.

See: [SELECT](sql/select.md).

### Primary key

Primary key — a unique and mandatory table key; a table has at most one primary
key.

See: [Column constraints](sql/ddl.md#42-column-constraints).

### Privilege

Privilege — the right to perform an operation or access an object. System
privileges apply to operations, object privileges to specific objects; roles
group privileges into a named set.

See: [DCL](sql/dcl.md).

### Procedure

Procedure — a PSM subprogram that performs actions and returns results through
`OUT` and `IN OUT` parameters. It does not return a value through `RETURN`.

See: [PSM](sql/psm.md).

### PSM

PSM (Persistent Stored Modules) — the stored subprogram language: procedures,
functions, packages and triggers. It supports variables, cursors, exceptions,
dynamic SQL and packages.

See: [PSM](sql/psm.md).

### Queue

Queue — an object for storing messages. Messages are enqueued with `ENQUEUE`
and dequeued with `DEQUEUE`.

See: [Queues](sql/ddl.md#107-queues).

### Receiver

Receiver — a replication thread that receives changes from the sender and
passes them to the applier.

See: [Replication](sql/ddl.md#111-replication).

### Recovery

Recovery — applying archived and current logs to a restored database to bring
it to a consistent state.

See: [Restore and recovery](sql/ddl.md#restore-and-recovery).

### Redo log

Redo log — a change log used for recovery after a failure and for replication.
The current log is switched with `ALTER SYSTEM SWITCH LOGFILE`.

See: [Files](sql/ddl.md#2-files).

### Replication

Replication — transfer of table changes from one server to another. It
supports `LAZY`, `EAGER`, `NOWAIT` and `CONSISTENT` modes, as well as sender,
receiver and applier roles.

See: [Replication](sql/ddl.md#111-replication).

### Restore

Restore — copying database or tablespace files from a backup before applying
logs.

See: [Restore and recovery](sql/ddl.md#restore-and-recovery).

### Role

Role — a named set of privileges that can be granted to a user.

See: [Users and roles](sql/ddl.md#9-users-and-roles).

### Rollback

Rollback (`ROLLBACK`) — undoing changes of the current transaction or its part
down to a savepoint.

See: [DCL](sql/dcl.md).

### Row

Row — a set of column values of one table record.

See: [DDL](sql/ddl.md).

### R-tree

R-tree — a spatial index that compares minimum bounding rectangles (MBR) of
geometry objects. It is created for `GEOMETRY` columns.

See: [Spatial data](sql/spatial.md).

### Savepoint

Savepoint — a named point inside a transaction to which a partial rollback can
be performed without rolling back the whole transaction.

See: [DCL](sql/dcl.md).

### Schema

Schema — the namespace of objects owned by a user. The schema name usually
matches the user name.

See: [Users and roles](sql/ddl.md#9-users-and-roles).

### SCN

SCN (System Change Number) — a monotonically increasing database change
number. It is used for consistent reads, snapshots and recovery.

See also: [MVCC](#mvcc), [Checkpoint](#checkpoint).

### Segment

Segment — a set of extents belonging to one object: a table, index, LOB or
queue. A segment is placed in a tablespace.

See: [Tablespaces](sql/ddl.md#3-tablespaces).

### Sender

Sender — a replication thread that reads the log and sends changes to a remote
server.

See: [Replication](sql/ddl.md#111-replication).

### Sequence

Sequence — an object that generates numeric values with a specified
increment. Values are obtained through `NEXTVAL`; the current value is
available through `CURRVAL` after the first `NEXTVAL`.

See: [Sequences](sql/ddl.md#7-sequences).

### Session

Session — a client connection to the database. Variables, settings and the
current transaction belong to the session.

See: [DCL](sql/dcl.md).

### Shard

Shard — a component of a distributed DBVM configuration. The coordinator
accepts queries, data is stored on data nodes, and objects can be local or
sharded.

See: [Sharding](../explanation/architecture.md#49-sharding).

### Shard key

Shard key — a column or set of columns used to distribute rows across data
nodes.

See: [Sharding](../explanation/architecture.md#49-sharding).

### Shared memory

Shared memory — a memory area used by server processes for common structures
and buffers.

See: [Configuration](configuration.md).

### Snapshot

Snapshot — a consistent state of data at a particular moment.
`ALTER DATABASE BEGIN/END SNAPSHOT` fixes an MVCC snapshot for export.

See: [Snapshots](sql/ddl.md#snapshots).

### SQLCODE

SQLCODE — a PSM variable containing the numeric code of the current exception.
Outside a handler it is `0`.

See: [PSM](sql/psm.md).

### SQLERRM

SQLERRM — a PSM variable containing the text of the current exception.

See: [PSM](sql/psm.md).

### SRID

SRID (Spatial Reference Identifier) — a numeric identifier of a spatial
coordinate system. `0` means that no SRID is set.

See: [Spatial data](sql/spatial.md).

### Startup phase

Startup phase — a database initialization stage: `PROCESS`, `CONTROL`, `META`,
`SERVICE`.

See: [Startup and shutdown](sql/ddl.md#startup-and-shutdown).

### Synonym

Synonym — an alternative name for a table, view, sequence, procedure, function
or another synonym. It can be private or public.

See: [Synonyms](sql/ddl.md#8-synonyms).

### Tablespace

Tablespace — a container that groups files or memory areas holding object
segments. It can be disk, memory, volatile or temporary.

See: [Tablespaces](sql/ddl.md#3-tablespaces).

### Tempfile

Tempfile — a file in which a temporary tablespace stores intermediate query
results.

See: [Files](sql/ddl.md#2-files).

### Temporary tablespace

Temporary tablespace — a tablespace for intermediate query results; it uses
tempfiles.

See: [Tablespaces](sql/ddl.md#3-tablespaces).

### Transaction

Transaction — a logical unit of work that ends with a commit (`COMMIT`) or a
rollback (`ROLLBACK`). Changes inside a transaction are atomic and isolated
from other transactions.

See: [DCL](sql/dcl.md).

### Trigger

Trigger — a PSM block that is automatically executed on `INSERT`, `UPDATE` or
`DELETE` of a table, or on a change to a view.

See: [Triggers](sql/ddl.md#101-triggers).

### Typeset

Typeset — a named set of PSM type declarations (records and associative
arrays) that can be used in procedures and functions.

See: [PSM](sql/psm.md).

### Undo

Undo — data that allows a transaction to be rolled back and previous row
versions to be restored for multi-version reads.

See also: [MVCC](#mvcc), [Transaction](#transaction).

### Unique key

Unique key — a constraint that forbids duplicate values; `NULL` is allowed.

See: [Column constraints](sql/ddl.md#42-column-constraints).

### User

User — a database account with a password, a default schema and a set of
privileges.

See: [Users and roles](sql/ddl.md#9-users-and-roles).

### View

View — a named query stored in the dictionary and used as a table.

See: [Views](sql/ddl.md#6-views).

### Volatile tablespace

Volatile tablespace — a memory area for temporary tables. Its contents are
cleared when the server restarts.

See: [Tablespaces](sql/ddl.md#3-tablespaces).

### WKB / EWKB

WKB (Well-Known Binary) — a binary spatial data format; EWKB extends it with
SRID. They are used by `ST_ASBINARY`, `ST_ASEWKB`, `ST_GEOMFROMWKB` and
`ST_GEOMFROMEWKB`.

See: [Spatial data](sql/spatial.md).

### WKT / EWKT

WKT (Well-Known Text) — a text spatial data format; EWKT extends it with the
`SRID=…;` prefix. They are used by `GEOMETRY'…'` literals and
`ST_ASTEXT`/`ST_ASEWKT`.

See: [Spatial data](sql/spatial.md).

[Back to section](README.md) · [Home](../README.md)
