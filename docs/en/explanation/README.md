[Home](../README.md)

# Architecture and internals

Explanations of how the system is built and why it works the way it does:
architecture, MVCC, tablespaces, journal, replication.

This section answers "why". Discussions and diagrams are appropriate here, but
not step-by-step instructions or reference tables.

## Documents

- [Architecture](architecture.md) — Overall model, processes, threads, and subsystems.
- [Storage](storage.md) — Tablespaces, pages, data files.
- [MVCC and transactions](mvcc.md) — Multi-versioning, locks and journal.
- [Backup and recovery](backup-recovery.md) — How the journal, backup and recovery work.
- [Replication](replication.md) — Log-based replication: modes, roles, conflicts, and transport.
- [Database startup and shutdown](startup-shutdown.md) — DBMS startup and shutdown phases.
- [Memory tablespaces](memory-tablespaces.md) — How in-memory tablespaces work.
- [Protocol](protocol.md) — How a session and protocol exchange work.

[Home](../README.md)
