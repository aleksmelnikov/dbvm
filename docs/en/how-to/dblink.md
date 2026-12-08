[Back to section](README.md) · [Home](../README.md)

# Database Link

Accessing objects of a remote database through a Database Link: enabling the
module, configuring a target in `dblink.conf`, starting the `AltiLinker`
process, creating a link, and reading and changing remote data. The example uses
two DBVM databases.

## Contents

1. [Preparation](#1-preparation)
2. [Configuring a target](#2-configuring-a-target)
3. [Starting AltiLinker](#3-starting-altilinker)
4. [Creating a link](#4-creating-a-link)
5. [Reading data](#5-reading-data)
6. [Changing data](#6-changing-data)
7. [Managing links](#7-managing-links)
8. [Diagnostics](#8-diagnostics)
9. [Errors](#9-errors)
10. [Limitations](#10-limitations)
11. [Related documents](#11-related-documents)

## 1. Preparation

Database Link is disabled by default. Enable it in
`$ALTIBASE_HOME/conf/altibase.properties`:

```ini
DBLINK_ENABLE = 1
```

The property is read at startup, so restart the server:

```bash
server stop
server start
```

Verify that the value has been applied:

```sql
SELECT NAME, VALUE1
FROM V$PROPERTY
WHERE NAME = 'DBLINK_ENABLE';
```

Create the configuration file from the template:

```bash
cp "$ALTIBASE_HOME/conf/dblink.conf.sample" \
   "$ALTIBASE_HOME/conf/dblink.conf"
```

## 2. Configuring a target

`dblink.conf` describes the `AltiLinker` process and connection targets. Enable
the linker and set its port:

```ini
ALTILINKER_ENABLE = 1
ALTILINKER_PORT_NO = 4110
```

Port `4110` must be free on the server. In the `TARGETS`
section, describe the remote database:

```ini
TARGETS = (
    (
        NAME           = "target1"
        JDBC_DRIVER    = "/opt/dbvm/altibase_home/lib/Altibase.jar"
        CONNECTION_URL = "jdbc:Altibase://db2.example.com:20300/mydb"
        USER           = "app"
        PASSWORD       = "app"
    )
)
```

| Parameter | Purpose |
|---|---|
| `NAME` | Target name for `USING` in `CREATE DATABASE LINK`. |
| `JDBC_DRIVER` | Absolute path to the JDBC driver JAR file. |
| `CONNECTION_URL` | JDBC URL of the remote database. |
| `USER`, `PASSWORD` | Remote database credentials. |

The DBVM driver is `$ALTIBASE_HOME/lib/Altibase.jar`. The database name in the
URL (`mydb`) is required but is not checked against the remote `DB_NAME`. If
the JDBC driver requires an explicit class, add `JDBC_DRIVER_CLASS_NAME`.

The file is read when `AltiLinker` starts, so restart the process after
editing it.

## 3. Starting AltiLinker

Start the process from a `SYSDBA` session:

```sql
ALTER DATABASE LINKER START;
```

Check the state:

```sql
SELECT STATUS, SESSION_COUNT, REMOTE_SESSION_COUNT,
       JVM_MEMORY_USAGE, START_TIME
FROM V$DBLINK_ALTILINKER_STATUS;
```

Stopping and starting again applies the changed `dblink.conf`:

```sql
ALTER DATABASE LINKER STOP;
ALTER DATABASE LINKER START;
```

If the process does not stop, use `ALTER DATABASE LINKER STOP FORCE`.
Diagnostic information about the process is written by
`ALTER DATABASE LINKER DUMP`.

## 4. Creating a link

The example assumes that user `app` and table `app.items` exist on both
databases. The link is created in the current schema and points to a target
from `dblink.conf`:

```sql
CONNECT sys/manager as sysdba;

GRANT CREATE DATABASE LINK TO app;
GRANT CREATE PUBLIC DATABASE LINK TO app;

CONNECT app/app;

CREATE PRIVATE DATABASE LINK link1
    CONNECT TO app IDENTIFIED BY app
    USING target1;
```

`PRIVATE` makes the link available to its owner and to `SYSDBA` sessions.
`PUBLIC` opens it to all users. Use a different name for the public link:

```sql
CREATE PUBLIC DATABASE LINK link2
    CONNECT TO app IDENTIFIED BY app
    USING target1;
```

`USING` takes a target name, not a connection string. The credentials after
`CONNECT TO` belong to the remote database; they may differ from the local
ones.

Verify that the link is registered:

```sql
SELECT LINK_NAME, LINK_TYPE, TARGET_NAME, CREATED
FROM SYSTEM_.SYS_DATABASE_LINKS_
WHERE LINK_NAME = 'LINK1';
```

The query is executed by `SYS`: the `SYS_DATABASE_LINKS_` meta table belongs to
the system schema.

## 5. Reading data

The `@` notation executes a SELECT on the remote database:

```sql
SELECT id, name
FROM app.items@link1
WHERE id > 10;
```

Through `@`, only tables and views are available, and the statement must be a
SELECT. For an arbitrary query, use `REMOTE_TABLE`:

```sql
SELECT *
FROM REMOTE_TABLE(link1, 'SELECT id, name FROM app.items WHERE id > 10');
```

`REMOTE_TABLE` passes the query text to the remote database. The remote
database executes it as the user from `CONNECT TO`.

Verify that the query returns rows from the remote table rather than a local
one:

```sql
SELECT COUNT(*) FROM app.items@link1;
```

## 6. Changing data

DML and DDL statements on the remote node are executed by the
`REMOTE_EXECUTE_IMMEDIATE` procedure:

```sql
EXEC REMOTE_EXECUTE_IMMEDIATE(
    'link1',
    'INSERT INTO app.items VALUES (2, ''remote'')');
```

The first argument is the link name, and the second is the statement text for
the remote database. Commit behavior is determined by
`DBLINK_GLOBAL_TRANSACTION_LEVEL` and
`DBLINK_REMOTE_STATEMENT_AUTOCOMMIT`. Check the result on the remote database
or through the link:

```sql
SELECT id, name FROM app.items@link1 WHERE id = 2;
COMMIT;
```

The same mechanism is used for schema changes:

```sql
EXEC REMOTE_EXECUTE_IMMEDIATE(
    'link1',
    'CREATE INDEX idx_items_name ON app.items (name)');
```

Before executing DDL, make sure the remote user has the required privileges.

## 7. Managing links

Dropping a link:

```sql
DROP PRIVATE DATABASE LINK link1;
DROP PUBLIC DATABASE LINK link1;
```

The type in `DROP` must match the type used at creation. A private link can be
dropped by its owner or by `SYS`; a public link can be dropped by `SYS` or
`SYSTEM_`, or by a user with the `DROP PUBLIC DATABASE LINK` privilege.

State of remote transactions and statements:

```sql
SELECT * FROM V$DBLINK_GLOBAL_TRANSACTION_INFO;
SELECT * FROM V$DBLINK_REMOTE_STATEMENT_INFO;
SELECT * FROM V$DBLINK_REMOTE_TRANSACTION_INFO;
```

These views help find stuck remote statements and transactions. Before stopping
the linker, make sure there are no unfinished remote transactions.

## 8. Diagnostics

The connection to the target is tested through the link itself:

```sql
SELECT COUNT(*) FROM app.items@link1;
```

If the query fails, check in this order:

1. `DBLINK_ENABLE` is `1`.
2. `ALTILINKER_ENABLE` is `1`, and the process is running.
3. Port `ALTILINKER_PORT_NO` is free and reachable.
4. `JDBC_DRIVER` points to an existing JAR.
5. `CONNECTION_URL` contains the correct host, port, and database name.
6. `USER`/`PASSWORD` credentials are valid on the remote database.

Linker and session state:

```sql
SELECT * FROM V$DBLINK_ALTILINKER_STATUS;
SELECT * FROM V$DBLINK_LINKER_SESSION_INFO;
SELECT * FROM V$DBLINK_LINKER_DATA_SESSION_INFO;
```

## 9. Errors

| Code | Cause | Action |
|---|---|---|
| `ERR-C1031` | Database Link is disabled. | Enable `DBLINK_ENABLE` and `ALTILINKER_ENABLE`. |
| `ERR-C1005` | Failed to parse `dblink.conf`. | Check the syntax and quoting. |
| `ERR-C1006` | Failed to open `dblink.conf`. | Check the path and permissions. |
| `ERR-C1015` | The link already exists. | Drop it or use another name. |
| `ERR-C1036` | The link was not found. | Check the name and schema. |

For exact code descriptions, see the
[error reference](../reference/error-codes.md).

## 10. Limitations

- `DBLINK_ENABLE` is read at server startup; a change requires a restart.
- `dblink.conf` is read when `AltiLinker` starts; restart the process after
  editing it.
- Only SELECT can be executed through `@`; DML and DDL require
  `REMOTE_EXECUTE_IMMEDIATE`.
- `REMOTE_TABLE` and `REMOTE_EXECUTE_IMMEDIATE` work with SQL text, so
  privileges are checked on the remote database.
- Link availability depends on the network and `ALTILINKER_PORT_NO`; when
  several databases run on one host, their ports must differ.
- Commit rules for remote changes are set by global transaction properties; the
  defaults are described in the
  [configuration reference](../reference/configuration.md).

## 11. Related documents

- [Database links](../reference/sql/ddl.md#112-database-links) — `CREATE`,
  `DROP`, and linker management syntax.
- [Configuration](../reference/configuration.md) — `DBLINK_*` and global
  transaction properties.
- [Data dictionary](../reference/data-dictionary.md) — `V$DBLINK_*` views and
  `SYS_DATABASE_LINKS_`.
- [Error codes](../reference/error-codes.md) — `ERR-C10xx`.
- [Database Link tutorial](../tutorials/dblink.md) — an end-to-end example with
  containers.

[Back to section](README.md) · [Home](../README.md)
