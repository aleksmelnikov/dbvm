[Back to section](README.md) · [Home](../README.md)

# Replication

DBVM replication transfers data changes between servers. It improves availability
and can distribute load, but it does not replace backup: replication keeps a
current copy, while a backup keeps the history of database states.

Replication is based on the redo log. The source server reads redo records,
converts them into XLog, and sends the XLog to the target server. XLog is the
internal binary replication record format that carries changes in a format
suitable for transfer and apply. The target applies the changes to its tables.
This approach does not re-execute the original SQL statements and preserves the
order of transaction changes.

The general transfer sequence is shown below:

```text
┌─────────────────────────── Source server ───────────────────────────┐
│  Redo log ────────► XLog ────────► Sender                           │
└──────────────────────────────────────┬──────────────────────────────┘
                                       │  Transfer
                                       │  TCP / IB / XLog files
                                       ▼
┌─────────────────────────── Target server ───────────────────────────┐
│  Receiver ────────► Applier ────────► Target tables                 │
└─────────────────────────────────────────────────────────────────────┘
```

Changes follow this path: redo log → XLog → transfer → apply. Transfer uses
TCP, InfiniBand (IB), or XLog files; the file-based variant is used in
`CONSISTENT` for failover/failback and recovery from XLog files. Offline
replication works with the active server's redo logs and metadata, not with
XLog files.

## Contents

- [1. Purpose and model](#1-purpose-and-model)
- [2. Components](#2-components)
- [3. Replication object and SN/XSN positions](#3-replication-object-and-snxsn-positions)
- [4. Modes](#4-modes)
    - [4.1. LAZY](#41-lazy)
    - [4.2. EAGER](#42-eager)
    - [4.3. CONSISTENT](#43-consistent)
    - [4.4. NOWAIT](#44-nowait)
- [5. Roles](#5-roles)
- [6. Directions and topologies](#6-directions-and-topologies)
    - [6.1. Direct replication](#61-direct-replication)
    - [6.2. Multi-hop replication](#62-multi-hop-replication)
- [7. Conflicts](#7-conflicts)
- [8. Options](#8-options)
- [9. Transport](#9-transport)
- [10. Failover and failback](#10-failover-and-failback)
- [11. SQL apply](#11-sql-apply)
- [12. Limitations](#12-limitations)
- [13. Related documents](#13-related-documents)

## 1. Purpose and model

Replication works at the table and partition level. For each source table or
partition, the corresponding target table or partition is specified. The mapping
is one-to-one: a table is replicated to a table, and a partition to a partition.

The main properties of the model are:

- changes are transferred through the log, not by re-executing SQL;
- replication can be one-way or bidirectional;
- bidirectional schemes require conflict resolution;
- transfer can go directly over the network or through XLog files in `CONSISTENT`;
- changes are applied in a separate replication transaction; in `EAGER` and
  `CONSISTENT`, the user transaction waits for apply confirmation on the target.

Replication does not replace Database Link or sharding. Database Link provides
access to remote objects, sharding distributes data and queries, and replication
maintains a copy of changes.

## 2. Components

| Component | Role |
|---|---|
| Replication manager | Starts and stops senders and receivers and stores replication object state. |
| Sender | Reads the log, builds XLog, and sends it to the receiver. |
| Receiver | Accepts XLog, checks the protocol version, and passes changes for apply. |
| Apply thread (applier) | Applies changes to the target tables. |
| Heartbeat | Monitors partner availability and detects connection loss. |

The check interval is set by `REPLICATION_HBT_DETECT_TIME` (6 seconds by
default), and the failure threshold by `REPLICATION_HBT_DETECT_HIGHWATER_MARK`
(5 by default).

Sender and receiver are threads inside the server process, not separate
processes. Normal replication creates a pair of threads; roles `FOR ANALYSIS`
use only a sender.

## 3. Replication object and SN/XSN positions

A replication object is created with `CREATE REPLICATION`. For normal
replication, it forms a pair with an object on the other server. By default,
object names match on both sides; for local replication, the `LOCAL` option
allows a different peer object name. Objects with the `FOR ANALYSIS` role work
with Log Analyzer and do not form a pair.

During the handshake, both sides compare the object name (taking `LOCAL` into
account), replication mode, conflict resolution policy, transaction table size,
the `RECOVERY`, `LOCAL`, and `DDL_REPLICATE` options, the database and national
character sets, and the `REPLICATION_FAILBACK_INCREMENTAL_SYNC` setting. A
mismatch causes an error.

The object defines:

- replication mode;
- role and additional options;
- remote server and port;
- table or partition list `FROM ... TO ...`;
- conflict resolution scheme, when needed.

A replication position is a point in the log and XLog from which the sender
continues transfer. It is tracked by `SN` and `XSN`: `SN` (sequence number)
identifies a position in the log, while `XSN` identifies a position in XLog. On
start, the sender continues from the saved `RESTART SN`.

The difference between the current log position and the position already sent
is called the **replication gap**. The larger the gap, the further the receiver
is behind.

| Statement | Action |
|---|---|
| `START` | Continues from the last saved position. |
| `QUICKSTART` | Starts from the current log position. |
| `SYNC` | Synchronizes tables, then starts transfer. |
| `SYNC ONLY` | Synchronizes tables without starting the sender. |
| `RESET` | Removes old metadata and resets XSN for a new synchronization. |

`SYNC` and `SYNC ONLY` transfer the current table contents. If the target
already contains rows with the same keys, the configured conflict resolution is
applied; without it, conflicting rows are not applied.

`RESET` is allowed only when the sender is stopped. Besides XSN, it resets the
started flag, failure detection time, and giveup time/XSN.

## 4. Modes

The mode is set when the object is created. The grammar accepts
`ALTER REPLICATION ... SET MODE`, but the current implementation does not
support it: the mode of an existing object cannot be changed.

| Mode | Behavior | Features |
|---|---|---|
| `LAZY` | Asynchronous: the master on the sender side commits without waiting for the receiver; the sender transfers the log after commit. | Default mode; lag and receiver delay are possible. |
| `EAGER` | Synchronous: the master waits for confirmation that the change was applied and committed on the remote side. | `EAGER` is required on both sides; a parallel sender is used; topology and option restrictions apply. |
| `CONSISTENT` | Consistent parallel replication: transactions are applied with consistency preserved; commit waits for apply on the receiver; used for failover and failback. | `PARALLEL APPLIER` is required; other roles and options are incompatible. |
| `NOWAIT` | In the current implementation it is normalized to `LAZY`. | Does not define separate user-visible behavior. |

### 4.1. LAZY

In `LAZY`, the master on the sender side commits immediately. The sender reads
the log, builds XLog, and sends it to the receiver. The receiver applies the
changes and commits the replication transaction independently of the master.

The advantage is minimal impact on master performance. The disadvantage is
possible receiver lag and growth of the replication gap under high load.

### 4.2. EAGER

In `EAGER`, the master does not commit until it receives confirmation that the
changes were applied and committed on the remote side. The mode requires
`EAGER` on both sides.

`EAGER` uses parallel sending: multiple senders can transfer changes at the same
time. The number of parallel senders is set by
`REPLICATION_EAGER_PARALLEL_FACTOR`.

`EAGER` restrictions:

- replication must be configured on both sides;
- a table can be mapped to only one table, without branching;
- some options, including `DDL_REPLICATE`, and SQL apply are incompatible with
  `EAGER`;
- `EAGER` is incompatible with `TRANSACTIONAL_DDL=1` and `GLOBAL_DDL=1`;
- after a network failure, a separate consistency check and failback are
  required.

### 4.3. CONSISTENT

`CONSISTENT` is a consistent parallel replication mode. It applies transactions
in parallel while preserving consistency and is used for failover and failback.
The master does not commit immediately: commit completion waits for the changes
to be applied on the receiver.

`CONSISTENT` does not weaken consistency compared with `EAGER`. Both modes wait
for apply on the receiver, but `EAGER` applies changes with one applier, while
`CONSISTENT` applies them in parallel while preserving a consistent apply order.

`CONSISTENT` requires `PARALLEL APPLIER`. All other roles and options are
incompatible with this mode. XLog files and
`ALTER REPLICATION ... FLUSH FROM XLOGFILE` are available in this mode.

### 4.4. NOWAIT

`NOWAIT` is accepted by the syntax, but in the current implementation it is
normalized to `LAZY`. No separate behavior is defined for user replication.

## 5. Roles

A role defines what a replication object does: normal transfer, log analysis, or
multi-hop transfer through an intermediate server.

| Role | Purpose |
|---|---|
| Normal replication | Transfers table changes to the target server. |
| `FOR ANALYSIS` | Creates a sender for log analysis; used by Log Analyzer. |
| `FOR ANALYSIS PROPAGATION` | Combines log analysis with the propagation role. |
| `FOR PROPAGATION` | Reads propagable records from the local log and sends them to the next server. |
| `FOR PROPAGABLE LOGGING` | Applies received changes and writes them to the local redo log as propagable. |

The `PROPAGABLE LOGGING` and `PROPAGATION` roles build a chain: source server →
intermediate server → target server. The intermediate server receives XLog,
applies the changes, and the `FOR PROPAGABLE LOGGING` role writes them to its
redo log as propagable records. A sender with the `FOR PROPAGATION` role reads
the records from there.

## 6. Directions and topologies

| Scheme | Description |
|---|---|
| One-way | One server sends changes, the other only applies them. |
| Bidirectional | Both servers send and apply changes; a conflict resolution scheme is required. |
| Master-slave | One side is the master, the other is the slave; master changes take priority in conflicts. |
| Multi-hop | Transfer through intermediate servers with `PROPAGABLE LOGGING` and `PROPAGATION`. |

For bidirectional (active-active) schemes, it is important not only to
configure transfer but also to choose a conflict resolution rule. Without it, an
insert, update, or delete of the same row on two servers can cause divergence.

### 6.1. Direct replication

The source → target scheme uses one replication object pair with matching names
(unless `LOCAL` is used):

| Server | Object | Role | Components |
|---|---|---|---|
| Source | `rep` | normal | sender: reads the redo log, builds XLog, and sends it |
| Target | `rep` | normal | receiver and applier: accepts XLog and applies the changes |

Changes are transferred directly over TCP/IB or through XLog files. The pair
can use `LAZY`, `EAGER`, or `CONSISTENT`. In a bidirectional scheme, both
servers run both a sender and a receiver, so conflict resolution is required.

### 6.2. Multi-hop replication

The source → intermediate → target scheme uses two different object pairs:
`rep_1` for the first hop and `rep_2` for the second.

| Server | Object | Role | Components |
|---|---|---|---|
| Source | `rep_1` | normal | sender: sends changes to the intermediate server |
| Intermediate | `rep_1` | `FOR PROPAGABLE LOGGING` | receiver: applies changes and writes them to the local redo log as propagable |
| Intermediate | `rep_2` | `FOR PROPAGATION` | sender: reads propagable records from the local redo log and sends them to the target |
| Target | `rep_2` | normal | receiver and applier: accepts and applies the changes |

The same tables or partitions must exist on the intermediate server: changes
are first applied there and then logged for the next hop. Transfer must go in
one direction, without cycles. `PROPAGABLE LOGGING` adds extra information such
as PK values to the log and may reduce performance. Using it together with
`RECOVERY` is not recommended.

## 7. Conflicts

A conflict occurs when a replication transaction cannot apply a change because
of an existing key, a missing row, a before-image mismatch, or a constraint
violation.

| Operation | Typical conflict cause |
|---|---|
| `INSERT` | Duplicate primary or unique key. |
| `UPDATE` | The row is missing or its before-image does not match the expected one. |
| `DELETE` | The row is missing or locked by a local transaction. |

DBVM supports several conflict resolution schemes:

| Scheme | How it works |
|---|---|
| User-oriented | Behavior is set by `REPLICATION_INSERT_REPLACE` and `REPLICATION_UPDATE_REPLACE`; delete conflicts end with an error. |
| Master-slave | One side is the master, the other is the slave; master changes take priority. |
| Timestamp-based | `TIMESTAMP` values in the after-image are compared; requires a column of type `TIMESTAMP` and `REPLICATION_TIMESTAMP_RESOLUTION` set to `1` (the default). |

Replacement for `INSERT` and `UPDATE` conflicts is controlled by two system
properties:

| Property | Value | Behavior |
|---|---|---|
| `REPLICATION_INSERT_REPLACE` | `0` (default) | `INSERT` conflicts are not replaced: a duplicate key causes a conflict or error. |
| `REPLICATION_INSERT_REPLACE` | `1` | The receiver deletes the existing row by key and inserts the new one (delete + insert). If the new row violates another constraint, the error remains. |
| `REPLICATION_UPDATE_REPLACE` | `0` (default) | `UPDATE` requires the before-image to match; a mismatch causes a conflict. |
| `REPLICATION_UPDATE_REPLACE` | `1` | `UPDATE` overwrites the row by primary key without comparing the before-image. If the row is absent, this does not become an `INSERT`. |

If `AS MASTER` or `AS SLAVE` is not specified in `CREATE REPLICATION`, these
properties are used.

`AS MASTER` and `AS SLAVE` are the object's conflict resolution policy in
`CREATE REPLICATION`:

| Object policy | Receiver behavior |
|---|---|
| `AS MASTER` | `CHECK`: applies a change only when the key and before-image match; otherwise a conflict. |
| `AS SLAVE` | `FORCE`: forcibly applies the change, replacing the local row. |
| not set | According to `REPLICATION_INSERT_REPLACE` and `REPLICATION_UPDATE_REPLACE`. |

`AS MASTER` and `AS SLAVE` are specified in `CREATE REPLICATION` on each
server. Apply behavior is determined by the local receiver object's policy;
during the handshake, both sides verify that the policies form a master/slave
pair. If both sides set a policy, the policies must be opposite: `AS MASTER` on
one side and `AS SLAVE` on the other. The same policy on both sides is
incompatible. If neither side sets a policy, the
`REPLICATION_INSERT_REPLACE` and `REPLICATION_UPDATE_REPLACE` properties are
used.

The timestamp scheme is used for a table with a `TIMESTAMP` column when
`REPLICATION_TIMESTAMP_RESOLUTION=1` (the default). It supports `INSERT` and
`UPDATE` and takes precedence over `AS MASTER`/`AS SLAVE` and the replacement
properties; `DELETE` still follows the AS policies. Clocks on both servers must
be synchronized; otherwise the comparison result is wrong.

LOB columns do not participate in conflict resolution: no key is defined and no
before-image is compared for them. The `altiComp` utility is used to find and
reconcile differences.

## 8. Options

Options are set in `CREATE REPLICATION ... OPTIONS ...`.
`ALTER REPLICATION ... SET ...` can change some of them; `V6_PROTOCOL` and
`LOCAL` are set only at creation time.

| Option | Purpose | Restrictions |
|---|---|---|
| `RECOVERY` | Continues replication after abnormal termination and prevents data divergence. | Incompatible with `OFFLINE`; not supported by the `ANALYSIS` and `ANALYSIS PROPAGATION` roles. |
| `GAPLESS` | Reduces lag and gaps during transfer. | Only for `LAZY`. |
| `GROUPING` | Groups several transactions into one transfer during a gap. | Only for `LAZY`. |
| `DDL_REPLICATE` | Transfers DDL changes to table structures. | Incompatible with `EAGER`, `OFFLINE`, `PARALLEL`, and `TRANSACTIONAL_DDL=1`; not supported by analysis roles. |
| `OFFLINE` | Reads the active server's redo logs and metadata from specified directories without a permanent network connection. | Only for `LAZY`; incompatible with `RECOVERY` and `DDL_REPLICATE`; not supported by the `ANALYSIS` role. |
| `PARALLEL n [size]` | Sets the number of parallel apply threads and the apply buffer size; `size` is specified in K, M, or G. | Required for `CONSISTENT`; incompatible with `EAGER` and `DDL_REPLICATE`. |
| `V6_PROTOCOL` | Uses replication protocol version 6. | Limited compatibility: LOB, `SYNC`, and `SYNC ONLY` are not supported. |
| `LOCAL peer_name` | Sets the peer object name for local replication. | Must not match the object's own name; incompatible with `EAGER`. |

Without `DDL_REPLICATE`, replication transfers only data changes; changes to
table structures must be applied consistently on both sides.

## 9. Transport

Replication supports several connection methods:

| Method | Features |
|---|---|
| TCP | Main network transport; used by default. |
| IB | InfiniBand; latency can be set with `latency`. |
| Unix domain socket | For servers on the same machine; set with `WITH UNIX_DOMAIN`. |

The receiver port is set by `REPLICATION_PORT_NO`. InfiniBand uses a separate
`REPLICATION_IB_PORT_NO`.

Transfer can go directly over the network or through XLog files. XLog files are
used in `CONSISTENT` for failover/failback and recovery from XLog files; the
statement `ALTER REPLICATION ... FLUSH FROM XLOGFILE` flushes accumulated files.
Offline replication reads the active server's redo logs and metadata from the
specified directories.

XLog files must be accessible to the other node through a shared file system
or after external copying. The server does not send XLog files over the
network; network replication sends XLog as a stream over TCP/IB.

When the connection is lost, the sender saves the restart position and retries
the connection. The receiver rolls back incomplete replication transactions so
that a partial set of changes is not applied.

## 10. Failover and failback

`CONSISTENT` supports failover and failback operations. They switch the load to
another node and then return it to the original one, using XLog files and saved
positions. The `FAILOVER` operation requires sharding to be enabled
(`SHARD_ENABLE`).

In `EAGER`, after an abnormal termination, synchronization is performed:
incremental and normal. Incremental synchronization finds records that could
have been committed on only one side and requests the missing changes. Normal
synchronization transfers the log that did not reach the recovered node.

Failback behavior is configured by `REPLICATION_FAILBACK_INCREMENTAL_SYNC` and
`REPLICATION_SERVER_FAILBACK_MAX_TIME`. For failback, replication must be
running on both sides.

## 11. SQL apply

`REPLICATION_SQL_APPLY_ENABLE=1` enables conversion of XLog into SQL statements
when metadata does not match. This is useful when source and target tables
differ in types, sizes, constraints, or indexes.

SQL apply is not a separate replication type; it is a way to apply XLog. The
number of primary key columns must match on both sides, and the `ECHAR` and
`EVARCHAR` types are not supported. SQL apply is not used with `EAGER`.

## 12. Limitations

- DBVM replication is log-based; there are no separate mechanisms based on
  triggers or statements.
- Tables and partitions are mapped one-to-one; the owner and object name are
  specified explicitly.
- Every replicated table must have a primary key and must not contain encrypted
  columns with the `SALT` policy.
- Partitioned tables must use the same partitioning method; range and list
  partitions must have the same conditions, and hash partitions must have the
  same order and count.
- Character sets and national character sets must match on both servers.
- LOB values do not participate in conflict resolution.
- `EAGER` requires `EAGER` on both sides and has topology and option
  restrictions.
- `CONSISTENT` requires `PARALLEL APPLIER` and is incompatible with other
  options and roles.
- `NOWAIT` works as `LAZY` in the current implementation.
- Replication does not replace backup and does not restore change history.

## 13. Related documents

- [Architecture](architecture.md#47-replication) — replication in the overall
  architecture.
- [Replication in DDL](../reference/sql/ddl.md#111-replication) — syntax of
  `CREATE`, `ALTER`, and `DROP REPLICATION`.
- [Replication setup](../how-to/replication.md) — practical steps.
- [Configuration](../reference/configuration.md) — replication properties.
- [Data dictionary](../reference/data-dictionary.md) — replication views and
  meta tables.
- [altiComp](../reference/utilities/alti-comp.md) — data comparison and
  synchronization.

[Back to section](README.md) · [Home](../README.md)
