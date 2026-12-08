[Back to section](../README.md) · [Home](../../README.md)

# altiComp

Compares data of two databases table by table and, if needed, brings them into
agreement. It is used to find and fix discrepancies that appeared during
replication.

**Required:** Two reachable DBVM databases with the same structure of the
compared tables; each table must have a primary key.

## Contents

1. [Syntax](#1-syntax)
2. [Options](#2-options)
3. [Configuration](#3-configuration)
4. [Example](#4-example)
5. [Unresolved issues](#5-unresolved-issues)

## 1. Syntax

```text
altiComp [-h] [-v] [-V] [-f config_file]
         [-m master_connection] [-s slave_connection]
         [-x commit_count] [-t max_thread] [-d log_dir]
         [sync|diff]
```

## 2. Options

| Option | Purpose |
|---|---|
| `-h` | Show help. |
| `-v` | Verbose mode: print the effective configuration, generated SQL, primary key sizes, limit warnings and commit counters. |
| `-V` | Show the version. |
| `-f` | Configuration file; the default name is derived from `argv[0]`: when started by full path, `.cfg` is looked up next to the executable; when started by name, in the current directory. Pass the sample explicitly: `-f $ALTIBASE_HOME/altiComp/altiComp.cfg`. |
| `-m` | Master connection string; takes precedence over `DB_MASTER`. |
| `-s` | Slave connection string; takes precedence over `DB_SLAVE`. |
| `-x` | Records per `COMMIT`; same as `COUNT_TO_COMMIT`. |
| `-t` | Maximum number of threads; same as `MAX_THREAD`. |
| `-d` | Log directory; same as `LOG_DIR`. |
| `sync` | Synchronize the data. |
| `diff` | Only compare and write the differences. |

The `sync`/`diff` mode given on the command line takes precedence over
`OPERATION` in the file. For `-x` and `-t` the file has precedence: if a key is
set in both places, the value from the file is used. For `-d` the command line
wins; if `LOG_DIR` is also set in the configuration, an error message is
printed. Do not set `-d` and `LOG_DIR` together.

## 3. Configuration

The sample file is `$ALTIBASE_HOME/altiComp/altiComp.cfg`. By default the
utility looks for `altiComp.cfg` in the current directory; another path is set
with `-f`.

### 3.1. General settings

| Setting | Default | Purpose |
|---|---|---|
| `DB_MASTER` | — | Connection string of the master database. Required. |
| `DB_SLAVE` | — | Connection string of the slave database. Required. |
| `OPERATION` | — | Mode: `DIFF` or `SYNC`. |
| `MAX_THREAD` | `-1` | Number of threads; `-1` means unlimited. |
| `COUNT_TO_COMMIT` | `1000` | Records per `COMMIT`. |
| `INSERT_TO_SLAVE` | `ON` | Insert rows missing from the slave into the slave. |
| `INSERT_TO_MASTER` | `ON` | Insert rows missing from the master into the master. |
| `UPDATE_TO_SLAVE` | `ON` | Update rows in the slave that differ from the master. |
| `DELETE_IN_SLAVE` | `ON` | Delete rows from the slave that are absent in the master. |
| `CHECK_INTERVAL` | — | Delay in milliseconds between processing tables. |
| `LOG_DIR` | program directory | Log directory. |
| `LOG_FILE` | `altiComp.log` | Name of the summary log. |
| `FILE_MODE_MAX_ARRAY` | `0` | `0` — regular fetching; `1` or more enables file mode with CSV output; the array fetch size is set only for values greater than `1`. |
| `LOG_EQ_MOSO` | `OFF` | Write matching rows to the table log. |
| `LOG_DF_MOSO` | `ON` | Write rows that differ in data. |
| `LOG_MOSX` | `ON` | Write rows that exist only in the master. |
| `LOG_MXSO` | `ON` | Write rows that exist only in the slave. |

`DELETE_IN_SLAVE = ON` is incompatible with `INSERT_TO_MASTER = ON` in
synchronization mode: the utility fails. When `sync` or `diff` is given on the
command line, `DELETE_IN_SLAVE` is disabled by default.

A connection string has the form:

```text
altibase://<user>:<password>@DSN=<host>;PORT_NO=<port>;NLS_USE=<charset>
```

For SSL, add `CONNTYPE=6`, `SSL_CA`, `SSL_CERT` and `SSL_KEY` (see the sample).

### 3.2. Table sections

Each table is described by its own section. The header holds the master table
name:

```text
[ T1 ]
TABLE   = T1
SCHEMA  = SYS
EXCLUDE = { i6 }
WHERE   = { i4 >= 0 AND i1 <= 100 }
```

| Key | Purpose |
|---|---|
| `[ ... ]` | Master table name. |
| `TABLE` | Name of the corresponding slave table. |
| `SCHEMA` | Slave schema. |
| `EXCLUDE` | Columns excluded from comparison; the primary key cannot be excluded. |
| `WHERE` | Row filter condition; applied to both databases. A `#` comment after the value is allowed; any other text after the closing brace is rejected. |

## 4. Example

The `altiComp.cfg` configuration file:

```text
DB_MASTER = altibase://sys:manager@DSN=master_host;PORT_NO=20300;NLS_USE=US7ASCII
DB_SLAVE  = altibase://sys:manager@DSN=slave_host;PORT_NO=20300;NLS_USE=US7ASCII

OPERATION = DIFF
LOG_DIR   = "."
LOG_FILE  = "altiComp.log"

[ T1 ]
TABLE  = T1
SCHEMA = SYS
```

Comparison:

```bash
altiComp -f altiComp.cfg diff
```

Summary log `altiComp.log`:

```text
[T1->T1]
Fetch Rec In Master: 4
Fetch Rec In Slave : 3
MOSX = DF, Count :          1
MXSO = DF, Count :          0
MOSO = DF, Count :          0
MOSO = EQ, Count :          3
```

`MOSX` means rows that exist only in the master, `MXSO` rows that exist only in
the slave, and `MOSO` rows present on both sides (`EQ` — equal, `DF` —
different). The full summary log also contains `SCAN TPS` and `Time` lines. By
default the table log contains only `MOSO DF`, `MOSX` and `MXSO` rows;
`MOSO[...]->EQ` rows require `LOG_EQ_MOSO = ON`. A table log fragment:

```text
MOSO[1,1]->EQ:PK->{1}
MOSO[2,2]->EQ:PK->{2}
MOSO[3,3]->EQ:PK->{3}
MOSX[4,3]->ID(4):PK->{4}
```

Synchronization:

```bash
altiComp -f altiComp.cfg sync
```

It moves the missing rows according to `INSERT_TO_SLAVE`, `INSERT_TO_MASTER`,
`UPDATE_TO_SLAVE` and `DELETE_IN_SLAVE`. The exit code is `0` in both modes,
even when differences are found: the result is read from the logs.

## 5. Unresolved issues

- The `-z` option is listed in the help, but is not accepted: the utility
  answers `invalid option -- 'z'`.
- `LOG_LEVEL` is accepted in the configuration file, but is not used in this build.

[Back to section](../README.md) · [Home](../../README.md)
