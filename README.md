<p align="center">
  <img src="docs/dbvm-logo.png" alt="Logo">
</p>

<p align="center">
  <b>English</b> · <a href="README.ru.md">Русский</a>
</p>

# DBVM

A general-purpose relational DBMS with hybrid on-disk and in-memory data
storage, Oracle-compatible SQL and a PL/SQL-compatible procedural language PSM.

## How the hybrid works: memory data and disk data in one query

<p align="center">
  <img src="docs/dbvm-tablespaces.png" alt="DBVM tablespaces: Memory, Disk and Volatile" width="900">
</p>

In DBVM, in-memory tables are not a cache of disk pages: data in memory and on disk is stored differently and has a different internal organization of data structures and indexes.

| Tablespace type | Purpose and storage | Logging and checkpoint | After server restart |
|---|---|---|---|
| **Memory** (`SYS_TBS_MEM_DATA`, `CREATE MEMORY TABLESPACE`) | Tables and indexes in RAM without a buffer pool; minimal latency | Redo log and checkpoint images | Data is recovered from checkpoint images and the redo log |
| **Disk** (`SYS_TBS_DISK_DATA`, `CREATE DISK TABLESPACE`) | Classic page-based storage in files on disk through a buffer pool | Redo log, undo, and checkpoints | Data is recovered from data files and the redo log |
| **Volatile** (`CREATE VOLATILE TABLESPACE`) | In-memory spaces for temporary tables; no checkpoint images | No redo logging or checkpoints; out-place MVCC in RAM supports `ROLLBACK` within a transaction | Data is cleared |

At the SQL level, memory and disk tables are exposed uniformly to the application. They can be joined in a single JOIN, modified within a single ACID transaction (with MVCC: out-place for memory tables and in-place with undo for disk tables), and processed in a single stored procedure. Volatile tables are intended for temporary data and are subject to the restrictions of temporary tables.

## Example: joining memory data and disk data

Here is an example: a table of active user sessions in memory and a user directory on disk.

```sql
-- 1. Create a table of active sessions in RAM
CREATE TABLE active_sessions (
    session_id    BIGINT PRIMARY KEY,
    user_id       INTEGER NOT NULL,
    last_activity DATE
) TABLESPACE SYS_TBS_MEM_DATA;

CREATE INDEX idx_active_sessions_user_id ON active_sessions(user_id) TABLESPACE SYS_TBS_MEM_DATA;

-- 2. Create a user directory on disk
CREATE TABLE users (
    user_id      INTEGER PRIMARY KEY,
    username     VARCHAR(64) NOT NULL
) TABLESPACE SYS_TBS_DISK_DATA;

-- 3. Insert test data
INSERT INTO users VALUES (101, 'alex_dev');
INSERT INTO active_sessions VALUES (9001, 101, SYSDATE);
COMMIT;

-- 4. Run a regular JOIN between the in-memory table and the on-disk table
SELECT s.session_id, u.username, s.last_activity
  FROM active_sessions s
  JOIN users u ON s.user_id = u.user_id;
```

Result:

```text
SESSION_ID | USERNAME  | LAST_ACTIVITY
-----------+-----------+--------------
9001       | alex_dev  | 24-DEC-2026
```

## Key Features

- **Hybrid storage.** Keep hot data in memory and the bulk of data on disk.
  Both models work within a single server.
- **Oracle-compatible SQL.** Familiar SQL constructs and an architecture
  close to Oracle simplify application migration and teamwork.
- **PL/SQL-compatible PSM.** Stored procedures, functions, triggers, packages,
  cursors, exception handling and dynamic SQL.
- **Support for standard packages** `DBMS_*`, `STANDARD`, `SYS_*`, `UTL_*`.
- **MVCC and ACID.** Concurrent access without excessive locking and
  transactional data integrity.
- **Replication and Database Link.** Data exchange between DBVM instances and
  access to remote databases through a single SQL interface.
- **Open source.** DBVM is developed as an open fork of Altibase Community
  Edition.

## Limitations and Specifics

- The project develops Oracle-compatible syntax and PL/SQL-compatible PSM to
  make application migration and the use of team skills easier.
  However, full compatibility is not guaranteed.

## Quick Start

- Quick start: [RU](https://aleksmelnikov.github.io/dbvm/ru/tutorials/quick-start.html) /
  [EN](https://aleksmelnikov.github.io/dbvm/en/tutorials/quick-start.html).
- Quick start (mirror): [RU](https://dbvmcom.sourcecraft.site/dbvm/ru/tutorials/quick-start.html) /
  [EN](https://dbvmcom.sourcecraft.site/dbvm/en/tutorials/quick-start.html).

## Documentation

- DBVM documentation: [RU](https://aleksmelnikov.github.io/dbvm/ru/index.html) /
  [EN](https://aleksmelnikov.github.io/dbvm/en/index.html) — tutorials, guides,
  reference manual and architecture description.
- DBVM documentation (mirror): [RU](https://dbvmcom.sourcecraft.site/dbvm/ru/reference/index.html) /
  [EN](https://dbvmcom.sourcecraft.site/dbvm/en/reference/index.html).
- [Installing from packages](pkg/native/README.md) — building RPM/DEB
  packages, installation and verification.
- [Building from source](INSTALL.Fedora.md) — environment setup and build
  on Fedora.
- The historical README of the original project is available in
  [docs/legacy/README-orig.md](docs/legacy/README-orig.md) for reference only.

## License

Licensing terms and the list of licenses are provided in [COPYING.readme](COPYING.readme).

## Contributing

Issues, suggestions and pull requests are welcome. If you want to help,
start with [CONTRIBUTING.md](CONTRIBUTING.md).

## Donations

The development of the project can be supported:

- ETH: `0x176080a4074AAf0792d32cA8eE94777070668C7E`
- BTC: `bc1qlk93dac9q23uk09vzmfa5204a5jc3wdcy6cf3k`
- SOL: `8dXF6kNCWf4KPSP3J49i4KNz4SgypPJ4Zbmd1xrxq3xN`
