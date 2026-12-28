[Back to section](README.md) · [Home](../README.md)

# Architecture

DBVM is a hybrid relational DBMS. Data can reside in memory and on disk while
clients use a single SQL interface. This combination provides the low latency
of memory access together with the capacity of disk tablespaces.

This article describes the overall model, server processes and threads, the
main subsystems, memory and storage organization, the query path, transactions,
logging, and recovery. Details of individual subsystems are covered in the
linked sections.

## Contents

- [1. Overall model](#1-overall-model)
    - [1.1. Architecture diagram](#11-architecture-diagram)
    - [1.2. Main elements](#12-main-elements)
    - [1.3. Element connections](#13-element-connections)
- [2. Processes](#2-processes)
    - [2.1. Server process](#21-server-process)
    - [2.2. Client processes](#22-client-processes)
    - [2.3. Service processes](#23-service-processes)
- [3. Server threads](#3-server-threads)
    - [3.1. Service threads](#31-service-threads)
    - [3.2. Tasks and thread reuse](#32-tasks-and-thread-reuse)
- [4. Subsystems](#4-subsystems)
    - [4.1. Communication](#41-communication)
    - [4.2. Sessions and statements](#42-sessions-and-statements)
    - [4.3. Query processing](#43-query-processing)
    - [4.4. Storage management](#44-storage-management)
    - [4.5. Transactions and locks](#45-transactions-and-locks)
    - [4.6. Logging and recovery](#46-logging-and-recovery)
    - [4.7. Replication](#47-replication)
    - [4.8. Database Link](#48-database-link)
    - [4.9. Sharding](#49-sharding)
    - [4.10. Audit](#410-audit)
    - [4.11. Client libraries and utilities](#411-client-libraries-and-utilities)
- [5. Memory and storage](#5-memory-and-storage)
    - [5.1. Server address space](#51-server-address-space)
    - [5.2. Tablespace types](#52-tablespace-types)
    - [5.3. Memory tablespace](#53-memory-tablespace)
    - [5.4. Disk tablespace](#54-disk-tablespace)
    - [5.5. Buffer pool](#55-buffer-pool)
    - [5.6. LOBs](#56-lobs)
    - [5.7. Tables and indexes](#57-tables-and-indexes)
- [6. Query path](#6-query-path)
    - [6.1. SELECT](#61-select)
    - [6.2. INSERT](#62-insert)
    - [6.3. UPDATE](#63-update)
    - [6.4. DELETE](#64-delete)
    - [6.5. DDL](#65-ddl)
- [7. Transactions and MVCC](#7-transactions-and-mvcc)
    - [7.1. Transaction lifecycle](#71-transaction-lifecycle)
    - [7.2. MVCC in memory tables](#72-mvcc-in-memory-tables)
    - [7.3. MVCC in disk tables](#73-mvcc-in-disk-tables)
    - [7.4. Isolation levels](#74-isolation-levels)
    - [7.5. Locks and deadlocks](#75-locks-and-deadlocks)
- [8. Log, checkpoints, and recovery](#8-log-checkpoints-and-recovery)
    - [8.1. Redo and undo](#81-redo-and-undo)
    - [8.2. Log anchor and log files](#82-log-anchor-and-log-files)
    - [8.3. Checkpoints](#83-checkpoints)
    - [8.4. Double write](#84-double-write)
    - [8.5. Recovery](#85-recovery)
    - [8.6. Backup and archive](#86-backup-and-archive)
- [9. Database startup and shutdown](#9-database-startup-and-shutdown)
- [10. Key properties](#10-key-properties)
- [11. Related documents](#11-related-documents)

## 1. Overall model

DBVM follows a client-server architecture. A client application connects to
the server over one of the supported protocols, sends requests, and receives
results. The server accepts connections, authenticates users, parses and
optimizes queries, accesses the storage management subsystem, and returns a
result set or an error message.

The architecture rests on several principles:

- **single server process** — all main subsystems run inside one server
  process, and concurrency is provided by threads;
- **hybrid storage** — a table can be placed in memory or on disk; the
  differences are hidden behind a common SQL interface;
- **MVCC** — multi-version concurrency control, where read and write operations
  do not block each other at row level;
- **WAL** (write-ahead logging) — a change record reaches the log before the
  modified page is written to disk;
- **modularity** — communication, query processing, storage, transactions,
  replication, and service functions are separated into independent
  subsystems.

### 1.1. Architecture diagram

The diagram shows the client process, the server process, the server process
memory structures, and the files used by the DBMS. Element names in the
diagram match the table below. `Server Memory` is the address space of the
server process.

```text
                               ┌────────────────────────────────┐
                               │ Client Process                 │
                               └────────────────┬───────────────┘
                                                │
                                                ▼
┌──────────────────────────────────────────────────────────────────────────────────────────────┐
│ Server Process                                                                               │
│ Dispatcher · Service Thread Pool · Service Thread · Load Balancer                            │
│ Replication Sender · Replication Receiver · Flusher · Check Point                            │
│ Log Flusher · Archiver · Ager                                                                │
└──────────────────────────────────────────────────────────────────────────────────────────────┘
                                                │
                                                ▼
┌──────────────────────────────────────────────────────────────────────────────────────────────┐
│ Server Memory                                                                                │
│ (address space of the server process)                                                        │
│ Global Memory Pool · Meta Cache · SQL Plan Cache                                             │
│ Database Buffer · Memory Database · Log Buffer                                               │
└──────────────────────────────────────────────────────────────────────────────────────────────┘
                                                │
                                                ▼
┌──────────────────────────────────────────────────────────────────────────────────────────────┐
│ Files                                                                                        │
│ Data Files · Memory Checkpoint Images · Online Logs · Archive Logs                           │
│ Log Anchor Files                                                                             │
└──────────────────────────────────────────────────────────────────────────────────────────────┘
```

The diagram is read from top to bottom. The client process connects to the
server. The server process accepts requests through the dispatcher and serves
them in the service thread pool; the load balancer adjusts the pool size. The
`Server Memory` block holds caches, buffers, and in-memory data. Background
threads service buffers, the log, and cleanup. Data and service structures are
stored in files.

### 1.2. Main elements

| Element | Location | Purpose |
|---|---|---|
| `Client Process` | Outside the server | Client application or utility: opens a connection, sends requests, and receives results. |
| `Server Process` | Server | The main `altibase` process that hosts DBVM threads and subsystems. |
| `Dispatcher` | Server process | Accepts new connections, creates tasks, and passes them to service threads. |
| `Service Thread Pool` | Server process | A set of service threads that can grow or shrink with load. |
| `Service Thread` | Server process | Serves a session, statement, and cursor; calls the query processor and storage manager. |
| `Load Balancer` | Server process | Monitors the service thread pool load and adds or removes threads. |
| `Global Memory Pool` | Server process memory | Shared pool for service structures and data used by multiple subsystems. |
| `Meta Cache` | Server process memory | Cache of object metadata: table, index, constraint, and catalog descriptions. |
| `SQL Plan Cache` | Server process memory | Cache of parsed and optimized plans; avoids repeated compilation. |
| `Database Buffer` | Server process memory | Buffer pool for disk tablespace pages. |
| `Memory Database` | Server process memory | In-memory tablespaces: pages, rows, and row versions. |
| `Log Buffer` | Server process memory | Buffer for redo records before they are flushed to log files. |
| `Replication Sender` | Server process | Reads the log and sends changes to the replication receiver. |
| `Replication Receiver` | Server process | Receives changes and applies them to the local database. |
| `Flusher` | Server process | Writes modified buffer pool pages to disk. |
| `Check Point` | Server process | Performs checkpoints and synchronizes data and service files. |
| `Log Flusher` | Server process | Flushes the log buffer to online logs. |
| `Archiver` | Server process | Copies filled online logs to the archive in archive logging mode. |
| `Ager` | Server process | Removes obsolete row versions in memory tables. |
| `Data Files` | Files | Data files of disk tablespaces. |
| `Memory Checkpoint Images` | Files | Checkpoint images of in-memory tablespaces. |
| `Online Logs` | Files | Current redo log files. |
| `Archive Logs` | Files | Archived log copies for media recovery. |
| `Log Anchor Files` | Files | Service files with checkpoint LSNs, the recovery start point, and file information. |

### 1.3. Element connections

The main flows between the diagram elements:

| Connection | What is transferred |
|---|---|
| `Client Process` → `Dispatcher` | Connection request and protocol frames. |
| `Dispatcher` → `Service Thread Pool` | A task for serving the connection. |
| `Service Thread Pool` → `Service Thread` | Assignment of the task to a specific thread. |
| `Load Balancer` → `Service Thread Pool` | Decision to add or remove service threads. |
| `Service Thread` ↔ `Meta Cache` | Reading and updating object metadata. |
| `Service Thread` ↔ `SQL Plan Cache` | Lookup, storage, and reuse of plans. |
| `Service Thread` ↔ `Global Memory Pool` | Allocation and use of shared memory structures. |
| `Service Thread` ↔ `Database Buffer` | Reading and changing disk tablespace pages. |
| `Service Thread` ↔ `Memory Database` | Reading and changing rows in memory tablespaces. |
| `Service Thread` → `Log Buffer` | Redo records for changes. |
| `Service Thread` → `Client Process` | Execution results and error messages. |
| `Data Files` → `Database Buffer` | Pages read from disk. |
| `Database Buffer` → `Flusher` → `Data Files` | Dirty pages and their flush to disk. |
| `Memory Database` → `Check Point` → `Memory Checkpoint Images` | Memory state and checkpoint images. |
| `Check Point` → `Log Anchor Files` | LSN and checkpoint settings. |
| `Log Buffer` → `Log Flusher` → `Online Logs` | Redo records and their flush to online logs. |
| `Online Logs` → `Archiver` → `Archive Logs` | Filled logs and their archive copies. |
| `Online Logs` → `Replication Sender` | Changes to be sent by replication. |
| `Replication Sender` → `Replication Receiver` | Change stream to a remote server. |
| `Replication Receiver` → `Database Buffer`, `Memory Database` | Application of received changes. |
| `Ager` → `Memory Database` | Removal of obsolete row versions in memory tables. |
| Transaction manager → `Undo` | A segment becomes reusable when its last commit SCN is not greater than the oldest active transaction SCN. |

## 2. Processes

### 2.1. Server process

The main DBVM process is `altibase`. It is started by the `altibase` program
and goes through a sequence of initialization phases. Inside the process run
the main thread, communication threads, service threads, and
background threads for logging, checkpoints, cleanup, and replication.

The main thread is responsible for initializing subsystems and moving between
startup phases. In normal operation the server is in the `SERVICE` phase; only
in this phase do user sessions receive access to the database.

The server does not start a separate process for every client connection.
Connections are served by threads inside one process, which reduces context
switching and memory-sharing overhead.

### 2.2. Client processes

A client can be:

- the `isql` interactive utility;
- an application using JDBC, ODBC, CLI, C API, or the precompiler;
- the `iloader` data load and unload utility;
- the `aexport` export utility;
- another program implementing the client side of the protocol.

Client libraries establish connections, package requests, parse responses,
handle cursors, and process errors. The client has no direct access to server
pages or logs: all operations go through the exchange protocol.

### 2.3. Service processes

Some functions are moved outside the server process:

- `altilinker` — the process that serves connections to remote databases
  through Database Link;
- `altiMon` — server monitoring;
- `checkServer` — state checking and actions after an abnormal termination;
- utilities such as `dumpla`, `dumplf`, `dumpdb`, and others — reading service
  files and diagnostics.

These processes are not part of the server core. They either connect to the
server as clients or work with database files directly during diagnostics and
maintenance, including when the server is stopped.

## 3. Server threads

Several groups of threads can be distinguished inside the server process.
Their exact number depends on configuration, the number of clients, and the
workload.

| Group | Purpose |
|---|---|
| Main thread | Initializes subsystems, moves between startup phases, and stops the server. |
| Dispatcher thread | Accepts new connections and distributes tasks among service threads. |
| Service threads | Process client sessions and statements. |
| Timer threads | Delayed calls, timeouts, and periodic service actions. |
| Job scheduler | Starts background jobs and internal operations. |
| Load balancer | Monitors service thread pool load and adjusts the number of threads. |
| Snapshot export thread | Serves a consistent MVCC snapshot for export. |
| Flushers | Write modified buffer pool pages to disk. |
| Log threads | Write and flush the log, archive it, and prepare log files. |
| Checkpoint thread | Performs checkpoints and synchronizes service files. |
| Cleanup threads | Remove obsolete row versions and free undo space. |
| Replication threads | Send, receive, and apply replication changes. |

### 3.1. Service threads

Service threads come in several kinds:

- shared threads for TCP/IP and Unix sockets;
- dedicated threads for individual connections;
- threads for IPC through shared memory;
- threads for IPCDA;
- auxiliary threads for internal tasks.

The mode is selected at connection time and depends on the protocol and server
settings. A shared thread can serve several connections, while a dedicated
thread is bound to one connection. Dedicated mode reduces contention for a
thread but increases the number of threads.

### 3.2. Tasks and thread reuse

A client connection is represented by a task. A task is associated with a
session, the current SQL statement, and the protocol context. While a task is
not executing, it can be moved to another service thread, for example during
load balancing. A thread is not permanently bound to a connection; a SQL
statement that is currently executing is not moved to another thread.

The server supports thread reuse. When the load decreases, excess service
threads can terminate; when the number of clients grows, new threads can be
created. This maintains the necessary number of threads without imposing a hard
limit on concurrent sessions.

The number of concurrent clients is limited by `MAX_CLIENT`. The number of
SQL statements that can be allocated in a session at once (prepared or
executing) is limited by `MAX_STATEMENTS_PER_SESSION`. Both limits affect
memory consumption and the number of active session structures.

## 4. Subsystems

DBVM is divided into several major subsystems. Each subsystem solves its own
problem and interacts with the others through internal interfaces.

| Subsystem | Role |
|---|---|
| Communication | Accepts connections, transfers frames, and supports protocols. |
| Sessions and statements | Authentication, session state, and statement lifecycle. |
| Query processing | Parsing, validation, optimization, and execution of SQL and PSM. |
| Storage management | Pages, records, indexes, tablespaces, and the buffer pool. |
| Transactions and locks | Transactions, SCN, locks, MVCC, and conflict resolution. |
| Logging and recovery | Redo, undo, checkpoints, archive logs, and recovery. |
| Replication | Transfers and applies changes between servers. |
| Database Link | Access to objects in a remote database. |
| Sharding | Distributes data and queries across nodes. |
| Audit | Logs selected user operations. |
| Client libraries and utilities | Server access and database maintenance. |

### 4.1. Communication

The communication layer accepts incoming connections, establishes the protocol
context, and transfers data between the client and the server. It is
independent of SQL logic: its job is to deliver frames and preserve the
integrity of the exchange.

The following connection methods are supported:

| Method | Scope | Features |
|---|---|---|
| TCP/IP | Client and server on different machines or in a network. | The main network protocol. |
| Unix socket | Client and server on the same machine. | Lower overhead than TCP/IP. |
| IPC | Client and server on the same machine. | Shared memory, high speed. |
| IPCDA | Client and server on the same machine. | Direct access to shared memory, minimal latency. |
| SSL/TLS | Secure connection. | Encryption and authentication. |

For IPC and IPCDA the server creates shared memory areas and exchange
channels. The number of channels is set by `IPC_CHANNEL_COUNT` and
`IPCDA_CHANNEL_COUNT`. If channels are not needed, they can be set to zero and
the server will use sockets only.

### 4.2. Sessions and statements

A session is the context of a client connection. It stores:

- the session identifier and state;
- user information and privileges;
- the current transaction;
- session settings: autocommit, isolation level, date format, NLS, and others;
- prepared statements and cursors;
- result and LOB buffers.

A session goes through several states:

| State | When set | What is allowed |
|---|---|---|
| `INIT` | After session creation | Connection setup and authentication. |
| `AUTH` | When authentication starts | User verification, handshake, and initial settings; SQL statements are not executed yet. |
| `READY` | When the session is prepared for XA operations | XA commands; regular SQL statements are not executed. |
| `SERVICE` | After successful authentication | Regular SQL statements, cursors, and transactions. |
| `END` | On normal disconnect | Session termination; an open transaction is committed. |
| `ROLLBACK` | On abnormal disconnect or sharded-session rollback | Session termination with transaction rollback. |

Each SQL statement is represented by a separate structure. The server stores
the query text, execution plan, parameters, cursor, and execution state.
Prepared statements can be reused, which reduces parsing and optimization
costs.

### 4.3. Query processing

SQL processing is divided into several stages:

1. **Parsing.** The query text is turned into a syntax tree.
2. **Validation.** Object names, types, privileges, and constraints are
   checked.
3. **Optimization.** The join order, table and index access methods, and the
   cost of alternatives are evaluated.
4. **Execution.** The plan is turned into a sequence of physical operations
   that access the storage manager.
5. **Result return.** Result rows are sent to the client through the
   protocol, in portions or through a cursor.

DDL, DML, and [PSM](../reference/sql/psm.md) use different sets of internal
query-processor modules, but the overall scheme is the same: parse, validate,
optimize, and execute.
DDL changes metadata and storage structures, DML works with rows, and PSM
executes procedural code and can call SQL statements.

The server caches plans and query texts. This allows an already parsed and
optimized plan to be reused when a query repeats with the same parameters and
settings. The cache does not bypass privilege checks or metadata validity
checks.

### 4.4. Storage management

The storage manager is the central subsystem responsible for pages, records,
indexes, tablespaces, and the buffer pool. It can be viewed as a set of layers:

| Layer | Purpose |
|---|---|
| Interface | A single entry point for query processing, replication, and other subsystems. |
| Application | Table, catalog, cleanup, and background operations. |
| Transaction | Transactions, locks, SCN, and version management. |
| Index | Indexes in memory, on disk, and in temporary spaces. |
| Record | Row format, headers, versions, LOBs, and service records. |
| Extractor | Reading and parsing data from pages. |
| Page | Pages, extents, and segments. |
| Recovery | Logging, checkpoints, and recovery. |
| Resource | Memory, buffers, disk files, and tablespaces. |

This separation allows the same query-processing logic to work with different
storage types: memory, disk, and temporary spaces.

### 4.5. Transactions and locks

A transaction is a logical unit of work that begins with the first statement
and ends with `COMMIT` or `ROLLBACK`. DBVM provides ACID properties: atomicity,
consistency, isolation, and durability.

The transaction manager is responsible for transactions. It assigns
identifiers, stores state, assigns SCNs (system change numbers), manages
savepoints, and interacts with the log. The lock manager is responsible for
locks: it maintains row and table locks, wait queues, and deadlock detection.

DBVM uses [MVCC](mvcc.md), so reads do not wait for writes and
writes do not wait for reads at row level. When a row changes, a new
version is created or an undo record is written, depending on the tablespace
type. Old row versions and undo records are reclaimed by background cleanup
threads when they are no longer needed by active transactions. For memory
tables, cleanup removes old row versions; for disk tables, undo segments are
marked as expired and become available for reuse.

### 4.6. Logging and recovery

To make changes durable, DBVM maintains a redo log. Log writes follow the WAL
principle: a change record must reach the log before the modified page is
written to disk. In archive logging mode, filled log files are copied to the
archive and used for recovery after a media failure.

In addition to redo, disk tablespaces use undo. Undo stores previous row
images and allows transactions to roll back and see a consistent
version of the data. For memory tablespaces, previous row versions are kept in
the tablespace itself and removed by the garbage collector
(`Ager`).

The log anchor is a service file that stores checkpoint LSNs and the point
from which recovery starts. See [Backup and recovery](backup-recovery.md) for
details.

### 4.7. Replication

DBVM supports [log-based replication](replication.md). Transaction changes
enter the log, where the replication sender reads them and sends them to the
receiver. The receiver applies the changes to its database.

Several components participate in replication:

- the replication manager controls replication objects and their state;
- the sender reads the log and transmits changes;
- the receiver accepts data and checks the protocol version;
- the apply thread applies changes to the target database;
- the heartbeat thread monitors partner availability.

Transfer can go directly over the network or through XLog files. The main modes
are `LAZY`, `EAGER`, `CONSISTENT`, and `NOWAIT`. Mode behavior, roles, conflict
resolution, options, and transport are described in
[Replication](replication.md).

### 4.8. Database Link

[Database Link](../reference/sql/ddl.md#112-database-links) provides access to
objects in another database. The DBVM server interacts with the `altilinker`
process, which maintains connections to remote databases and executes remote
statements.

Database Link uses global transactions: the local and remote transactions must
complete consistently. Connection management is performed with
`ALTER DATABASE LINKER`, and configuration is done through Database Link
properties.

### 4.9. Sharding

Sharding is an optional layer that distributes data and queries across nodes.
A coordinator node accepts a query, analyzes the shard key, and routes the
operation to the required data node. Data nodes store their parts of tables
and execute local operations.

Sharding uses node metadata, query analysis, and special protocol operations.
The feature is enabled by `SHARD_ENABLE`; when sharding is disabled, the
server operates as a regular non-sharded database.

### 4.10. Audit

Audit captures successful and unsuccessful execution of selected operations.
Conditions are defined by `AUDIT` and `NOAUDIT`; `DELAUDIT` removes a
condition. Audit can be object-level, user-level, or global; `BY SESSION` and
`BY ACCESS` control whether one summary record or one record per access is
written.

Audit is controlled by `ALTER SYSTEM START AUDIT`, `STOP AUDIT`, and
`RELOAD AUDIT`. Conditions are stored in the system catalog, and audit logs
are written to the directory set by `AUDIT_LOG_DIR`; file size and buffers are
configured by `AUDIT_FILE_SIZE`, `AUDIT_BUFFER_SIZE`,
`AUDIT_BUFFER_FLUSH_SIZE`, and `AUDIT_BUFFER_FULL_SKIP`. The `altiAudit`
utility converts audit logs to text.

See [DCL](../reference/sql/dcl.md#8-auditing) for details.

### 4.11. Client libraries and utilities

Client libraries implement the exchange protocol and provide an API for
applications. The distribution includes JDBC, ODBC, CLI, C API, and the
precompiler; see [Drivers](../reference/drivers/README.md). Utilities such as
`isql`, `iloader`, `aexport`, `altiComp`, `altiProfile`, and `altiAudit` solve
administrative and data-transfer tasks; see
[Utilities](../reference/utilities/README.md).

Utilities are not part of the server process. They connect to the server as
clients or work with database files directly during diagnostics and
maintenance, including when the server is stopped.

## 5. Memory and storage

### 5.1. Server address space

The server process uses several kinds of memory:

- **in-memory tablespace memory** — pages and records of tables stored
  entirely in memory;
- **buffer pool** — a cache of disk tablespace pages;
- **shared memory** — IPC/IPCDA channels and common service structures;
- **session and statement memory** — connection state, plans, cursors, and
  result buffers;
- **service pools** — log, lock, transaction, and background-thread structures.

In-memory tablespace memory resides in the address space of the server process.
It is not a file cache: memory table pages are the primary storage location,
while checkpoint image files are used for recovery after a restart.

### 5.2. Tablespace types

The table lists the tablespace types, what they store, and their key differences.
The type determines whether data is kept in memory or on disk and which objects
the tablespace is intended for.

| Type | Location | Stores | Features |
|---|---|---|---|
| System | Disk and memory | System catalog and service objects. | Created during database initialization. |
| Temporary | Disk | Intermediate query and sort results. | Contents are not preserved after restart. |
| Undo | Disk | Previous row versions for disk tables. | Used for rollback and MVCC. |
| User | Disk | User tables and indexes on disk. | The main disk storage. |
| Memory | Memory | Tables and indexes placed in memory. | Fast access, checkpoint images on disk. |
| Volatile | Memory | Temporary tables. | Cleared on restart. |

Here, “System” is an umbrella type: system tablespaces include both memory and
disk components. `SYS_TBS_MEM_DIC` (system dictionary) and `SYS_TBS_MEM_DATA`
(system data) reside in memory; `SYS_TBS_DISK_DATA`, `SYS_TBS_DISK_UNDO`, and
`SYS_TBS_DISK_TEMP` reside on disk.

Disk tablespaces, including temporary ones, consist of pages grouped into
extents and segments. The extent size is set when the tablespace is created.
In-memory tablespaces have no extents or segments: the unit of placement is a
page; the tablespace size and growth step are set at creation. The location of
files and checkpoint image directories can be changed with
`ALTER TABLESPACE`.

### 5.3. Memory tablespace

In a memory tablespace, pages and records reside in process memory. When a row
changes, a new version is created while the old one remains available to
transactions that need a consistent snapshot. The garbage collector removes
versions that are no longer needed.

For durability, checkpoint images are written to disk. A tablespace usually
maintains a pair of images used alternately. This allows the server to survive
a failure during a checkpoint: if the latest image is damaged, the previous
one can be used.

Checkpoint image directories are set when the tablespace is created and can be
changed with `ALTER TABLESPACE`. If a directory is unavailable or full, the
checkpoint cannot complete, so free space must be monitored.

### 5.4. Disk tablespace

A disk tablespace stores data in files. Pages are read into the buffer pool,
modified in memory, and flushed to disk as needed. Disk tables use undo
records: they allow a transaction to roll back and see a previous
row version.

A disk tablespace contains data pages and service pages. Undo records are
placed in the undo tablespace, and intermediate results are placed in the
temporary tablespace. Segments and extents manage object placement; the exact
structure depends on the object type and tablespace settings.

### 5.5. Buffer pool

The buffer pool is a cache of disk tablespace pages. It consists of buffer
frames and buffer control blocks (BCBs). Each BCB describes a page: tablespace
number, page number, state, LSN, fix count, and touch count.

A hash table is used to find a page. The page to evict is chosen from an LRU
list split into hot and cold zones. Pages are evicted from the cold zone; when
the hot zone exceeds its limit, hot pages are moved to the cold zone.

Besides the LRU list, the buffer pool maintains a free-buffer list
(`prepare list`), a dirty-page list, and a checkpoint list. The `prepare list`
holds buffer frames prepared for reuse; at pool initialization, all frames are
placed there. Flushers write dirty pages to disk. Before a page is written,
the log must be flushed: this is the WAL requirement. To protect against a
partially written page, double write is used: the page is first written to a
double-write file (`dwfileN.dwf`) and then to the data file.

### 5.6. LOBs

LOB values (`BLOB`, `CLOB`) are stored separately from ordinary rows. A row
contains a locator, an identifier by which the server finds the LOB data. LOBs
have their own read, write, and resize operations. For disk tables, LOBs can be
placed in a separate tablespace and configured with `LOB ... STORE AS`.

### 5.7. Tables and indexes

The table type is determined by the tablespace in which the table is created:

| Table type | Tablespace | Features |
|---|---|---|
| Disk | Disk | Data is stored in files; pages are cached in the buffer pool. |
| Memory | In-memory | Pages and rows reside in memory; checkpoint images are stored on disk. |
| Temporary | Volatile | Created with `CREATE [GLOBAL] TEMPORARY TABLE`; `ON COMMIT` controls deletion on commit/rollback or preservation until the end of the session; cleared on restart. |

Indexes speed up row searches and constraint checks. DBVM supports two index
types:

| Type | Structure | Use | Features |
|---|---|---|---|
| `BTREE` | B+-tree | Regular, unique, and function-based indexes, primary keys; memory and disk tables | Default type; up to 32 columns |
| `RTREE` | R-tree | Spatial indexes on `GEOMETRY` columns; memory and disk tables | Not unique and not composite |

An index type is not the same as its properties and modes:

- **`UNIQUE`** — requires unique key values and creates a unique B-tree index;
  uniqueness is not supported for `RTREE`.
- **`LOCAL`** — creates a local index with one index partition per table
  partition. A local index can be either `BTREE` or `RTREE`.
- **`LOCALUNIQUE`** — enforces uniqueness within each local index partition;
  it requires `LOCAL` and is not supported for `RTREE`.
- **`DIRECTKEY`** — a B-tree mode for memory tables: the key value is stored
  directly in the index node. It uses the first column of a composite key;
  compressed and encrypted columns are not supported. Without `MAXSIZE`, the
  maximum direct-key size is 8 bytes.
- **`TDRTREE`** — the grammar accepts this type, but it is not registered in
  the current implementation and fails with `ERR-11059`.

## 6. Query path

The common part of the path — connection, request frame, task assignment,
session and privilege checks, and statement parsing — is the same for all
statements. DML statements then perform plan optimization; DDL follows its own
metadata validation and change path. Below, `SELECT` shows the full path, while
the other statements show the differences at the execution stage.

### 6.1. SELECT

1. The client connects and authenticates.
2. The communication layer receives the request frame and passes it to the
   dispatcher.
3. The dispatcher assigns the task to a service thread.
4. The service thread finds the session, checks its state and privileges.
5. The query processor parses the text, validates objects, and builds a plan.
6. The optimizer chooses an access method: scan, index, or join.
7. The executor asks the storage manager for rows.
8. The storage manager reads pages from memory or the buffer pool.
9. The result is formed in a buffer and sent to the client in portions as the
   cursor fetches them.
10. `SELECT` creates no undo or redo; `FOR UPDATE` locks are held until
    `COMMIT` or `ROLLBACK`.

### 6.2. INSERT

1. Parsing, validation, and optimization are performed as in `SELECT`.
2. The executor evaluates values, applies `DEFAULT`, and checks `NOT NULL`,
   `CHECK`, uniqueness (`UNIQUE`, `PRIMARY KEY`), and referential constraints.
3. The storage manager identifies the target table and partition and finds
   space for the new row.
4. For a disk table, the page is read into the buffer pool; for a memory
   table, the row is placed in a memory page.
5. A new row version is formed; an undo record is created when needed.
6. Index entries are updated.
7. A redo record is written to the log.
8. The client receives the number of inserted rows. On `COMMIT`, the changes
   become visible; on `ROLLBACK`, the insert is undone.

### 6.3. UPDATE

1. Parsing, validation, and optimization are performed as in `SELECT`.
2. The executor finds rows, checks the `WHERE` condition, and locks them.
3. The current version is read for each row.
4. For a disk table, the previous image is saved in undo; for a memory table,
   the old version remains available for reading.
5. The new row value is written, constraints are checked, and indexes are
   updated.
6. A redo record is written to the log.
7. The client receives the number of updated rows. On `COMMIT`, the new
   version becomes visible; on `ROLLBACK`, the previous version is restored.

### 6.4. DELETE

1. Parsing, validation, and optimization are performed as in `SELECT`.
2. The executor finds rows, checks the `WHERE` condition, and locks them.
3. Referential constraints are checked; if references exist, the operation
   may fail.
4. For a disk table, the previous image is saved in undo; for a memory table,
   the row is marked as deleted.
5. Indexes are updated; a redo record is written to the log.
6. The client receives the number of deleted rows. On `COMMIT`, the deletion
   becomes visible; on `ROLLBACK`, the row is restored.

### 6.5. DDL

1. The processor parses the statement and validates the object, syntax, and
   privileges.
2. The server acquires a lock on the object and checks that the metadata state
   allows the change.
3. The system catalog and metadata cache are updated.
4. The storage manager creates, changes, or releases segments and extents as
   needed.
5. If the table structure changes, the related indexes are rebuilt.
6. A redo record is written to the log; the new object definition becomes
   visible.
7. Locks are released.

DDL behavior depends on the session mode:

| Session | `TRANSACTIONAL_DDL` | COMMIT before DDL | DDL behavior | On DDL failure |
|---|---|---|---|---|
| Autocommit | any | No: there is no uncommitted DML | A successful DDL statement is committed immediately; `TRANSACTIONAL_DDL` has no effect. | Only the DDL changes are rolled back. |
| Non-autocommit | `0` (default) | Yes: the current transaction is committed | DDL runs and commits separately. | Only the DDL changes are rolled back; previously committed DML remains. |
| Non-autocommit | `1` | No | A DDL statement that supports transactional mode joins the current transaction; `COMMIT`/`ROLLBACK` covers both DML and DDL. | Rollback to the savepoint before DDL: DDL changes are undone, while earlier DML in the transaction remains. |

The examples assume that `tx_ddl_demo` does not exist yet; each script drops it
at the end.

**Example 1: `TRANSACTIONAL_DDL=0`**

```sql
CREATE TABLE tx_ddl_demo (id INTEGER PRIMARY KEY, v INTEGER);
ALTER SESSION SET AUTOCOMMIT = FALSE;
ALTER SESSION SET TRANSACTIONAL_DDL = 0;

INSERT INTO tx_ddl_demo VALUES (1, 10);
ALTER TABLE tx_ddl_demo ADD COLUMN (ddl_col INTEGER);
ROLLBACK;

SELECT * FROM tx_ddl_demo;
SELECT column_name
FROM system_.sys_columns_ c
JOIN system_.sys_tables_ t ON c.table_id = t.table_id
WHERE t.table_name = 'TX_DDL_DEMO'
ORDER BY c.column_order;

DROP TABLE tx_ddl_demo;
```

Result: the `INSERT` is committed before the DDL, and the DDL is committed
separately, so `ROLLBACK` no longer reverts anything.

| ID | V | DDL_COL |
|---|---|---|
| 1 | 10 | `NULL` |

| COLUMN_NAME |
|---|
| ID |
| V |
| DDL_COL |

**Example 2: `TRANSACTIONAL_DDL=1`**

```sql
CREATE TABLE tx_ddl_demo (id INTEGER PRIMARY KEY, v INTEGER);
ALTER SESSION SET AUTOCOMMIT = FALSE;
ALTER SESSION SET TRANSACTIONAL_DDL = 1;

INSERT INTO tx_ddl_demo VALUES (1, 10);
ALTER TABLE tx_ddl_demo ADD COLUMN (ddl_col INTEGER);
ROLLBACK;

SELECT * FROM tx_ddl_demo;
SELECT column_name
FROM system_.sys_columns_ c
JOIN system_.sys_tables_ t ON c.table_id = t.table_id
WHERE t.table_name = 'TX_DDL_DEMO'
ORDER BY c.column_order;

DROP TABLE tx_ddl_demo;
```

Result: `ROLLBACK` undoes both the `INSERT` and the `ALTER TABLE`.

| ID | V |
|---|---|

`No rows selected.`

| COLUMN_NAME |
|---|
| ID |
| V |

## 7. Transactions and MVCC

### 7.1. Transaction lifecycle

A transaction begins with the first statement that requires a transaction
context. It can end with an explicit `COMMIT` or `ROLLBACK`, or when a session
disconnects. With `TRANSACTIONAL_DDL=0`, DDL commits the current transaction;
with `TRANSACTIONAL_DDL=1`, DDL joins it and does not complete it.

With `AUTOCOMMIT = TRUE`, each statement completes automatically, so `SELECT`
does not leave an open transaction. With `AUTOCOMMIT = FALSE`, the first
`SELECT` from a table opens a transaction, which remains until `COMMIT` or
`ROLLBACK`.

Example setup:

```sql
DROP TABLE tx_demo;
CREATE TABLE tx_demo (id INTEGER PRIMARY KEY, v INTEGER);
INSERT INTO tx_demo VALUES (1, 10);
COMMIT;
```

**Autocommit enabled**

```sql
ALTER SESSION SET AUTOCOMMIT = TRUE;
SELECT v FROM tx_demo WHERE id = 1;
SELECT COUNT(*) FROM V$TRANSACTION WHERE SESSION_ID = SESSION_ID();
```

The second query returns `0`: the session has no open transaction.

**Autocommit disabled**

```sql
ALTER SESSION SET AUTOCOMMIT = FALSE;
SELECT v FROM tx_demo WHERE id = 1;
SELECT COUNT(*) FROM V$TRANSACTION WHERE SESSION_ID = SESSION_ID();
ROLLBACK;
```

The second query returns `1`: the `SELECT` opened a transaction, and `ROLLBACK`
closes it.

On commit, the server writes a completion record to the log, releases
resources, and makes the changes visible to other transactions. On rollback,
the server uses undo or previous row versions to restore the data.

### 7.2. MVCC in memory tables

Memory tables use out-place MVCC: when a row changes, a new version is created
and the old one remains in the table. Versions are linked together, and a
transaction reads the version that matches its snapshot.

After commit, old versions become unnecessary when active transactions can no
longer see them; the garbage collector (`Ager`) then removes them. While a
transaction is active, the collector cannot remove versions that may be needed
for its reads or rollback. Long transactions therefore increase the memory
occupied by tables.

### 7.3. MVCC in disk tables

Disk tables use in-place MVCC: the new version is written in place of the old
one, and the previous image is saved in undo. A row contains a reference to
the undo record and a transaction status slot (TSS) identifier. The TSS stores
the transaction state and commit SCN.

A transaction that needs a previous version follows the undo chain until it
finds a suitable SCN. Once a version is no longer needed, its space can be reused
once the segment's commit SCN is no greater than the oldest active transaction
SCN.
Undo space is limited, so long transactions and frequent updates can exhaust
it.

### 7.4. Isolation levels

DBVM supports the following isolation levels:

- `READ COMMITTED` — reads a consistent version as of the statement;
- `REPEATABLE READ` — repeated reads of already read rows return the same
  result; rows newly committed by other transactions may become visible;
- `SERIALIZABLE` — transactions behave as if executed sequentially.

The isolation level is set for a session or transaction. By default,
consistent read is used, so reads do not block writes.

```sql
ALTER SESSION SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
ALTER SESSION SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
ALTER SESSION SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
```

Example setup:

```sql
DROP TABLE iso_demo;
CREATE TABLE iso_demo (id INTEGER PRIMARY KEY, v INTEGER);
INSERT INTO iso_demo VALUES (1, 10);
COMMIT;
```

`AUTOCOMMIT = FALSE` keeps both `SELECT` statements in one transaction: the
first `SELECT` opens it, and the final `COMMIT` closes it and releases locks.

**`READ COMMITTED`**

Session 1:

```sql
ALTER SESSION SET AUTOCOMMIT = FALSE;
ALTER SESSION SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

SELECT v FROM iso_demo WHERE id = 1; -- 10
-- session 2 runs UPDATE and COMMIT
SELECT v FROM iso_demo WHERE id = 1; -- 20
COMMIT;
```

Session 2:

```sql
UPDATE iso_demo SET v = 20 WHERE id = 1;
COMMIT;
```

| Read | `v` |
|---|---|
| First | 10 |
| Repeated after `COMMIT` | 20 |

**`REPEATABLE READ`**

Session 1:

```sql
ALTER SESSION SET AUTOCOMMIT = FALSE;
ALTER SESSION SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;

SELECT v FROM iso_demo WHERE id = 1; -- 10
-- session 2 tries UPDATE and waits
SELECT v FROM iso_demo WHERE id = 1; -- 10
COMMIT;
```

Session 2:

```sql
UPDATE iso_demo SET v = 20 WHERE id = 1;
COMMIT;
```

| Read | `v` |
|---|---|
| First | 10 |
| Repeated before transaction end | 10 |

The `UPDATE` in session 2 waits for session 1 to finish its transaction.

**`SERIALIZABLE`**

Session 1:

```sql
ALTER SESSION SET AUTOCOMMIT = FALSE;
ALTER SESSION SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;

SELECT v FROM iso_demo WHERE id = 1; -- 10
-- session 2 tries UPDATE and waits
SELECT v FROM iso_demo WHERE id = 1; -- 10
COMMIT;
```

Session 2:

```sql
UPDATE iso_demo SET v = 20 WHERE id = 1;
COMMIT;
```

| Read | `v` |
|---|---|
| First | 10 |
| Repeated before transaction end | 10 |

`SERIALIZABLE` uses a table read lock: the whole table is locked, not just the
selected row. The `UPDATE` in session 2 therefore waits for session 1 to finish
and runs after its `COMMIT`.

What `SELECT` locks:

| Level or form | What is locked |
|---|---|
| `READ COMMITTED` | Nothing: selected rows are not locked. |
| `REPEATABLE READ` | Read rows until the end of the transaction. |
| `SERIALIZABLE` | The whole table, not only the selected rows. |
| `SELECT ... FOR UPDATE` | Selected rows until `COMMIT`/`ROLLBACK`. |

### 7.5. Locks and deadlocks

To modify a row, a transaction acquires a lock. Locks can be row-level or
table-level; table locks are used for DDL and operations that affect a whole
table.

| Lock | Level | Acquired when | Released when |
|---|---|---|---|
| Row read lock | Row | `SELECT` in `REPEATABLE READ` | `COMMIT`/`ROLLBACK` |
| Row modification lock | Row | `INSERT`, `UPDATE`, `DELETE`, `SELECT ... FOR UPDATE` | `COMMIT`/`ROLLBACK` |
| Parent-row lock for a foreign key | Row | A foreign key is checked while the child table changes | `COMMIT`/`ROLLBACK` |
| `ROW SHARE` (`IS`) | Table | `LOCK TABLE ... ROW SHARE` | `COMMIT`/`ROLLBACK` |
| `ROW EXCLUSIVE` (`IX`) | Table | `INSERT`, `UPDATE`, `DELETE`, `MERGE` | `COMMIT`/`ROLLBACK` |
| `SHARE UPDATE` (`IS`) | Table | `LOCK TABLE ... SHARE UPDATE` | `COMMIT`/`ROLLBACK` |
| `SHARE` (`S`) | Table | `SELECT` in `SERIALIZABLE`; `LOCK TABLE ... SHARE` | `COMMIT`/`ROLLBACK` |
| `SHARE ROW EXCLUSIVE` (`SIX`) | Table | Direct-path `INSERT ... SELECT`; `LOCK TABLE ... SHARE ROW EXCLUSIVE` | `COMMIT`/`ROLLBACK` |
| `EXCLUSIVE` (`X`) | Table | DDL; `LOCK TABLE ... EXCLUSIVE` | `COMMIT`/`ROLLBACK`; with `UNTIL NEXT DDL`, after the next DDL |

There are no separate transaction-level index locks: index pages are protected
by service latches, while concurrent row access is governed by row and table
locks. A foreign key check locks the parent row until the transaction completes.

DDL locks:

| DDL | Table lock |
|---|---|
| `CREATE TABLE` | The new table; existing tables are not locked, except parent tables of foreign keys |
| `CREATE TABLE ... AS SELECT` | X on the new table; the source is read according to `SELECT` rules |
| `ALTER TABLE` (columns, `DEFAULT`, nullability, rename, options, row movement, tablespace, access) | X |
| `ALTER TABLE ADD/DROP CONSTRAINT` for `PRIMARY KEY`, `UNIQUE`, `CHECK` | X |
| `ALTER TABLE ADD/DROP FOREIGN KEY` | X on the child and parent tables |
| `CREATE/DROP INDEX`, `ALTER INDEX REBUILD/RENAME` | X |
| `DROP TABLE` | X |
| `TRUNCATE TABLE` | X |
| `RENAME TABLE` | X |
| Partition DDL (`ADD`/`DROP`/`MERGE`/`SPLIT`/`COALESCE`/`TRUNCATE`/`RENAME` partition) | X on the table; individual partition steps may use IX |
| `COMMENT ON TABLE/COLUMN` | IS; only metadata changes |
| `CREATE/DROP/ALTER TRIGGER` | X |

If a transaction waits for a lock, the server checks whether the wait forms a
cycle. When a cycle is found, one transaction is rolled back to break the
deadlock. In the normal mode this does not require a separate background
thread: the check is performed while waiting for a lock. In spinlock mode, a
dedicated thread performs deadlock detection.

## 8. Log, checkpoints, and recovery

### 8.1. Redo and undo

The redo log contains records of changes that must be replayed after a
failure. Undo contains the information needed for rollback and for reading
previous versions. For memory tables, previous versions are kept in the tables
themselves; for disk tables, they are kept in the undo tablespace.

Log writes happen before page writes. This guarantees that after a failure
the server can recover changes that were committed but had not yet reached the
data files.

### 8.2. Log anchor and log files

The log anchor is a service file that stores checkpoint LSNs, the recovery
start point, checkpoint settings, and file information. The server maintains
three log anchor copies (`loganchor0`, `loganchor1`, `loganchor2`) so that
losing one file does not destroy the database.

Log files are created as they fill. The current file can be switched with
`ALTER SYSTEM SWITCH LOGFILE`. In archive logging mode, filled files are
copied to the archive and can be used for recovery after a media failure.

### 8.3. Checkpoints

A checkpoint records a consistent database state and reduces recovery time.
Memory tablespaces use fuzzy checkpoints and a pair of checkpoint images
written alternately. Disk tablespaces use fuzzy checkpoints: dirty pages are
not all flushed at once but as needed.

Checkpoints are triggered by time, by the number of log file switches, and by an
administrator command. The server continues to serve transactions during a
checkpoint.

### 8.4. Double write

When a page is written to disk, a power failure in the middle of the operation
can leave a partially written page. Such a page cannot be recovered from the
redo log alone.

Double write solves this problem: the page is first written to a double-write
file (`dwfileN.dwf`) and then to the data file. After a failure, the server can
use the complete copy from the double-write file and restore the damaged page.
The double-write directory is set by `DOUBLE_WRITE_DIRECTORY`.

### 8.5. Recovery

At startup the server goes through recovery phases. The `CONTROL` phase
prepares storage and provides media recovery commands; the `META` phase runs
restart recovery and checks metadata; the `SERVICE` phase opens the database
to users.

Recovery at restart (restart recovery) uses the log anchor, the log, and
checkpoint images. The server replays committed changes, rolls back incomplete
transactions, and brings pages to a consistent state. If the database was shut
down abnormally, recovery runs automatically on the next startup.

### 8.6. Backup and archive

A full or incremental backup creates copies of database files. Consistent
backups use archive logging: archive logs allow changes made after the copy to
be applied.

Details about backup types, command sequences, and failure recovery are in
[Backup and recovery](backup-recovery.md).

## 9. Database startup and shutdown

Server startup goes through the following phases:

| Phase | Purpose |
|---|---|
| `PRE-PROCESS` | Prepares the environment and top-level managers. |
| `PROCESS` | Creates or drops a database and provides limited access to service views. |
| `CONTROL` | Initializes storage, opens log anchor files, and provides media recovery commands. |
| `META` | Opens the database, runs restart recovery, and checks metadata. |
| `SERVICE` | Normal operation: user sessions and queries. |

Transitions go forward only: the server cannot return from `SERVICE` to a
previous phase. Users other than `SYS` can connect only in the `SERVICE`
phase.

Shutdown can be:

- `NORMAL` — the server waits for clients to disconnect and then terminates;
- `IMMEDIATE` — the server disconnects sessions, rolls back incomplete
  transactions, and terminates;
- `EXIT` (`ABORT`) — abnormal termination; recovery runs on the next startup.

For details about the startup and shutdown sequence, see
[Database startup and shutdown](startup-shutdown.md).

## 10. Key properties

Server behavior is configured through `altibase.properties`. The
properties most important for understanding the architecture are:

| Property | Effect |
|---|---|
| `MAX_CLIENT` | Maximum number of concurrent clients. |
| `MAX_STATEMENTS_PER_SESSION` | Maximum number of SQL statements per session. |
| `BUFFER_AREA_SIZE` | Size of the buffer pool for disk pages. |
| `BUFFER_FLUSHER_CNT` | Number of buffer pool flusher threads. |
| `IPC_CHANNEL_COUNT` | Number of IPC channels. |
| `IPCDA_CHANNEL_COUNT` | Number of IPCDA channels. |
| `LOG_FILE_SIZE` | Size of a log file. |
| `CHECKPOINT_INTERVAL_IN_SEC` | Time-based checkpoint interval. |
| `CHECKPOINT_INTERVAL_IN_LOG` | Checkpoint interval by number of log file switches. |
| `DOUBLE_WRITE_DIRECTORY` | Directory for double-write files. |
| `REPLICATION_PORT_NO` | Replication port. |
| `SHARD_ENABLE` | Enables sharding. |

Specific values depend on the workload, data volume, and available memory.
The full property reference is in [Configuration](../reference/configuration.md).

## 11. Related documents

- [Data storage](storage.md) — pages, extents, segments, and files.
- [MVCC and transactions](mvcc.md) — row versions, locks, and isolation.
- [Backup and recovery](backup-recovery.md) — redo, undo, checkpoints,
  and recovery.
- [Replication](replication.md) — transferring and applying changes.
- [Database startup and shutdown](startup-shutdown.md) — phases and shutdown modes.
- [In-memory tablespaces](memory-tablespaces.md) — the structure of memory
  tablespaces.
- [Protocol](protocol.md) — sessions and protocol exchange.
- [Tablespaces](../reference/sql/ddl.md#3-tablespaces) — types, files, and
  properties.
- [Indexes](../reference/sql/ddl.md#5-indexes) — types and creation.
- [Replication in DDL](../reference/sql/ddl.md#111-replication) — setup
  statements.
- [Database links](../reference/sql/ddl.md#112-database-links) — Database
  Link.
- [DCL](../reference/sql/dcl.md) — transactions, locks, and privileges.
- [Configuration](../reference/configuration.md) — server properties.

[Back to section](README.md) · [Home](../README.md)
