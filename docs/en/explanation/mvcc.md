[Back to section](README.md) · [Home](../README.md)

# MVCC and transactions

DBVM uses multi-version concurrency control (MVCC). In the default
`READ COMMITTED` mode, reads do not block writes at row level: a transaction
sees a consistent snapshot of the data, and changes are represented as row
versions. In `REPEATABLE READ` and `SERIALIZABLE`, read locks are held, so a
competing write waits. Old versions are retained while active transactions
still need them.

For memory tables, versions remain in the table until the garbage collector
removes them. For disk tables, previous row images are stored in undo, and the
row references a transaction status slot. In both cases, version visibility is
determined by the snapshot SCN.

## Contents

- [1. Basic concepts](#1-basic-concepts)
- [2. Transaction lifecycle](#2-transaction-lifecycle)
- [3. Row versions in memory tables](#3-row-versions-in-memory-tables)
- [4. Row versions in disk tables](#4-row-versions-in-disk-tables)
- [5. Isolation levels](#5-isolation-levels)
- [6. Locks and deadlocks](#6-locks-and-deadlocks)
- [7. Savepoints and statement rollback](#7-savepoints-and-statement-rollback)
- [8. Commit and durability](#8-commit-and-durability)
- [9. Old version cleanup](#9-old-version-cleanup)
- [10. Monitoring](#10-monitoring)
- [11. Restrictions](#11-restrictions)
- [12. Related documents](#12-related-documents)

## 1. Basic concepts

| Concept | Meaning |
|---|---|
| `TID` | Transaction identifier. |
| `SCN` | System Change Number, a logical point in time that determines version visibility. |
| `View SCN` | Snapshot SCN with which a transaction or statement reads data. |
| `Commit SCN` | SCN assigned to a transaction at commit. |
| `Infinite SCN` | Marker for an active or not yet completed version. |
| `Init SCN` | Marker for a free or rolled-back version. |
| Snapshot | A set of row versions visible at a given `View SCN`. |

`SCN` is not the same as a log record number (`SN`): `SN` identifies a position
in the log, while `SCN` is a logical point of data visibility. A row version is
visible to a snapshot if it was created no later than that snapshot and did not
end before it.

## 2. Transaction lifecycle

A transaction starts with the first statement that needs a transactional
context. It can be completed with an explicit `COMMIT` or `ROLLBACK`; session
disconnection and some DDL statements also complete a transaction.

With `AUTOCOMMIT = TRUE`, every statement completes automatically. With
`AUTOCOMMIT = FALSE`, the first `SELECT` on a table opens a transaction, and it
remains open until `COMMIT` or `ROLLBACK`.

Main transaction states:

- active — changes are not yet visible to other transactions;
- prepared — changes are recorded in the log, but the commit decision has not
  been made yet (XA);
- committed — a `Commit SCN` is assigned, and the changes are visible to new
  snapshots;
- rolled back — changes are undone and versions are marked as unnecessary.

Before executing a statement, the server sets an implicit savepoint. If the
statement fails, its changes are rolled back and the transaction can continue.
Explicit savepoints allow part of a transaction to be rolled back with
`ROLLBACK TO SAVEPOINT`.

At commit, the server assigns a `Commit SCN`, writes transaction completion to
the log, and makes the changes visible. At rollback, the server restores previous
row versions: from the table itself for memory tables, and from undo for disk
tables.

If a cursor continues fetching after `COMMIT` (`FETCH ACROSS COMMITS`), the server
retains its snapshot as a legacy transaction: the cursor's `View SCN` is still
considered during cleanup until the cursor is closed.

## 3. Row versions in memory tables

Memory tables use out-place MVCC: an update creates a new version while the
previous version remains in the table. Versions are linked in a chain, and a
transaction selects the version visible to its snapshot.

A slot header stores two SCNs:

- the creation `SCN` of the version;
- the completion `SCN` of the version, which is also used for row locking.

For an active or locked version, the limit contains a service marker; after
commit, the previous version receives the completion `SCN`. If the limit
contains a lock marker, other transactions see the held row and wait or receive
a conflict.

Old versions remain in the table while at least one active transaction may read
them. The garbage collector (`Ager`) removes versions that are no longer needed
by any snapshot. A long transaction holds its old snapshot and prevents removal
of versions, so it increases memory usage.

Memory tables do not use a separate undo space: rollback relies on previous
versions that are still in the table.

## 4. Row versions in disk tables

Disk tables use in-place MVCC: a new version is written in place of the old one,
and the previous image is stored in undo. A row contains a reference to an undo
record and the identifier of a transaction status slot (TSS).

A TSS describes the transaction and stores its state:

- `ACTIVE` — the transaction is still running, and no `Commit SCN` is assigned;
- `COMMIT` — the transaction is committed, and the slot contains the `Commit
  SCN`;
- `ABORT` — the transaction is rolled back, and the version is marked with the
  initial SCN.

When reading, the server checks the TSS state and `Commit SCN`. If the row was
changed by a transaction that is not visible to the snapshot, the server follows
the undo chain to the previous version. The chain continues until it reaches a
version created no later than the `View SCN` and not ended before it.

To speed up repeated access, a committed transaction slot (CTS) caches the
`Commit SCN` for rows changed by a completed transaction. This reduces the
number of TSS accesses during visibility checks.

After an undo segment is no longer needed by any snapshot, the cleanup thread
marks it as obsolete, and its space can be reused. If the required version has
already been overwritten, the read fails with `ERR-111B8`
(`smERR_ABORT_StatementTooOld`): the data needed for consistent reading is no
longer available.

## 5. Isolation levels

DBVM supports three isolation levels:

| Level | Snapshot | Read locks | Repeated read | Phantoms |
|---|---|---|---|---|
| `READ COMMITTED` | New for each statement | Row read locks are not held | May change | Possible |
| `REPEATABLE READ` | New for each statement | Read rows are held until completion | Re-reading already read rows is protected by locks | Possible |
| `SERIALIZABLE` | New for each statement | Table `S` lock | Does not change within a read table | Excluded within a read table |

The level is set for a session or transaction:

```sql
ALTER SESSION SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
ALTER SESSION SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
ALTER SESSION SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
```

`READ COMMITTED` reads the version consistent at statement time: the snapshot
lasts until the end of the current statement. The next statement gets a new
snapshot and can see changes committed by another transaction.

`REPEATABLE READ` holds locks on rows it has read until the transaction
completes, so re-reading them returns the same versions and a competing write
waits. The `View SCN` is refreshed for every statement: rows newly committed by
other transactions become visible.

`SERIALIZABLE` also gets a new `View SCN` for each statement, but holds a table
read lock `S` until the transaction completes: the table, not individual rows,
is locked for reading. This excludes phantoms in a table the transaction has
already read, but reduces concurrency: a change to that table waits for the
reading transaction to finish. Other tables read later can show changes
committed after the transaction began.

`SELECT ... FOR UPDATE` reads the current version and locks the selected rows
until `COMMIT` or `ROLLBACK`. This form does not rely on the snapshot to protect
locked rows: a competing transaction waits for the lock to be released.

## 6. Locks and deadlocks

To modify a row, a transaction acquires a lock. Locks can be row-level or
table-level; table locks are used for DDL and operations that affect the whole
table.

| Lock | Level | When it is acquired |
|---|---|---|
| Row read lock | Row | `SELECT` in `REPEATABLE READ` |
| Row change lock | Row | `INSERT`, `UPDATE`, `DELETE`, `SELECT ... FOR UPDATE` |
| Parent row lock for a foreign key | Row | Foreign key check when a child table changes |
| `ROW SHARE` (`IS`) | Table | `LOCK TABLE ... ROW SHARE` |
| `ROW EXCLUSIVE` (`IX`) | Table | `INSERT`, `UPDATE`, `DELETE`, `MERGE` |
| `SHARE UPDATE` (`IS`) | Table | `LOCK TABLE ... SHARE UPDATE` |
| `SHARE` (`S`) | Table | `SELECT` in `SERIALIZABLE`; `LOCK TABLE ... SHARE` |
| `SHARE ROW EXCLUSIVE` (`SIX`) | Table | Direct-path `INSERT ... SELECT`; `LOCK TABLE ... SHARE ROW EXCLUSIVE` |
| `EXCLUSIVE` (`X`) | Table | DDL; `LOCK TABLE ... EXCLUSIVE` |

There are no separate transaction-level index locks: index pages are protected
by service latches, and concurrent row access is controlled by row and table
locks. A foreign key check locks the parent row until the transaction completes.

If a transaction waits for a lock, the server checks whether the wait forms a
cycle. When a cycle is detected, one transaction is chosen as a victim and
rolled back to break the deadlock. In the normal mode, the check is performed
while waiting for a lock; in spin-lock mode, a separate thread performs it.

## 7. Savepoints and statement rollback

An implicit savepoint is set before a statement. If the statement fails, the
server rolls back its changes to that point while the transaction remains
active. This allows work to continue after a constraint error or conflict.

An explicit savepoint is created with `SAVEPOINT`. `ROLLBACK TO SAVEPOINT` rolls
back changes made after it and keeps earlier transaction changes. `ROLLBACK`
without a savepoint rolls back the entire transaction.

Savepoints are also used inside replication conflict resolution: the receiver
can roll back a failed attempt to apply a change without rolling back the whole
replication transaction.

With `TRANSACTIONAL_DDL=1`, DDL runs inside a transaction: an implicit savepoint
is set before the DDL, so an error rolls back only its changes, not the whole
transaction.

## 8. Commit and durability

At `COMMIT`, the server:

1. Assigns a `Commit SCN` to the transaction.
2. Writes a transaction completion record to the log.
3. Flushes the log to disk according to the durability settings.
4. Makes the changes visible to new snapshots.

Until the transaction completes, its changes are not visible to other
transactions; the active version is marked with `Infinite SCN`. After `COMMIT`,
the version receives a `Commit SCN`, and snapshots created after that SCN see
the new value.

For memory tables, changes are protected by the redo log and checkpoint images;
a checkpoint is not required for commit. For disk tables, a page change enters
the buffer pool and the log; the page may be written to disk later. In both
cases, WAL guarantees that committed changes can be recovered after a failure.

## 9. Old version cleanup

The garbage collector (`Ager`) removes versions that are no longer needed by
active snapshots. For memory tables, it frees old row versions in the table.
For disk tables, it marks undo segments as obsolete, after which their space can
be reused.

The server tracks the minimum `View SCN` of active transactions. While a
transaction with an old snapshot exists, the versions needed by that snapshot
are retained. Long transactions therefore delay cleanup and increase undo or
memory usage. Cursors with `FETCH ACROSS COMMITS` have the same effect: their
snapshot is retained until the cursor is closed, even after the transaction has
committed.

## 10. Monitoring

| View | What it shows |
|---|---|
| `V$TRANSACTION` | Identifier, session, state, `COMMIT_SCN`, `MEMORY_VIEW_SCN`, `DISK_VIEW_SCN`, isolation level, and rollback progress. |
| `V$TRANSACTION_MGR` | Active transaction count, minimum disk `View SCN`, and manager state. |
| `V$LOCK` | Held tablespace, table and datafile locks (row locks are not shown). |
| `V$LOCK_WAIT` | Waits between transactions; helps detect deadlocks. |
| `V$LOCK_STATEMENT` | Session, query text, and the held and waited-for locks associated with it. |

Example:

```sql
SELECT ID, SESSION_ID, STATUS, COMMIT_SCN,
       MEMORY_VIEW_SCN, DISK_VIEW_SCN, ISOLATION_LEVEL
FROM V$TRANSACTION;

SELECT TOTAL_COUNT, ACTIVE_COUNT, SYS_MIN_DISK_VIEWSCN
FROM V$TRANSACTION_MGR;
```

## 11. Restrictions

- Long transactions delay cleanup of old versions and can exhaust undo or
  increase memory usage.
- If the required version has already been overwritten, the read fails with
  `ERR-111B8` (`smERR_ABORT_StatementTooOld`).
- `SERIALIZABLE` locks the table for reading and reduces concurrency.
- `SELECT ... FOR UPDATE` holds row locks until the transaction completes and
  may wait for another transaction.
- `READ COMMITTED` allows non-repeatable reads and phantoms.
- DDL and transactional DDL mode have separate rules; they are described in
  [Architecture](architecture.md#65-ddl).

## 12. Related documents

- [Architecture](architecture.md#7-transactions-and-mvcc) — where MVCC fits in
  the server model.
- [Data storage](storage.md) — pages, undo, and tablespaces.
- [In-memory tablespaces](memory-tablespaces.md) — row versions in memory and
  cleanup.
- [Backup and recovery](backup-recovery.md) — redo, undo, and recovery after a
  failure.
- [DCL](../reference/sql/dcl.md) — `COMMIT`, `ROLLBACK`, `SAVEPOINT`, and
  locks.
- [Data dictionary](../reference/data-dictionary.md) — `V$TRANSACTION`,
  `V$TRANSACTION_MGR`, `V$LOCK`, and `V$LOCK_WAIT`.

[Back to section](README.md) · [Home](../README.md)
