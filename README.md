<p align="center">
  <img src="docs/dbvm-logo.png" alt="Logo">
</p>

<p align="center">
  <b>English</b> · <a href="README.ru.md">Русский</a>
</p>

# DBVM

A general-purpose relational DBMS with hybrid on-disk and in-memory data
storage, Oracle-compatible SQL and a PL/SQL-compatible procedural language PSM.

<p align="center">
  <img src="docs/dbvm-hybrid-storage.png" alt="DBVM hybrid storage: in-memory and disk" width="640">
</p>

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
