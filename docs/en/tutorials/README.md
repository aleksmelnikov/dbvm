[Home](../README.md)

# Tutorials

Step-by-step learning of DBVM from scratch: from running a container to the
first database.

This section answers "teach me". It contains only sequential lessons that the
user works through from beginning to end.

## Documents

- [Quick start](quick-start.md) — running DBVM in a container: isql and shell modes, connecting to the database, queries and shutdown.
- [Working in isql](isql.md) — connecting to the database, help, queries and metadata, output formatting, variables, history, scripts and files.
- [First database](first-database.md) — a table, sequence, trigger, index, procedure, function, package, view and synonym in one example.
- [First queries](queries.md) — filtering, sorting, grouping, aggregates, joins and a subquery.
- [Transactions and visibility](transactions.md) — two sessions: visibility before commit, `COMMIT`, `ROLLBACK` and a check from the other session.
- [Import and export](import-export.md) — logical backup of a table with `iloader`: FORM file, export, load with replace and verification.
- [First backup](backup-restore.md) — enabling archivelog, an online backup and a check of the files; restore is described in the [how-to guide](../how-to/backup-restore.md).
- [Dblink](dblink.md) — connecting two DBVM databases: configuring `target1`, the link and a remote query.
- [Replication of two databases](replication.md) — Active — Standby: replication object, start and a check of a new row.

[Home](../README.md)
