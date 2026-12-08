[Back to section](README.md) · [Home](../README.md)

# Configuration

How to change a DBVM property: find it, check its current value, apply it on a
running server or with a restart, and roll back a failed change. The complete
list of properties is in the
[configuration reference](../reference/configuration.md).

## Contents

1. [Where properties are set](#1-where-properties-are-set)
2. [Checking a value](#2-checking-a-value)
3. [Changing on a running server](#3-changing-on-a-running-server)
4. [Changing with a restart](#4-changing-with-a-restart)
5. [Session settings](#5-session-settings)
6. [Client settings](#6-client-settings)
7. [Rolling back a change](#7-rolling-back-a-change)
8. [Common errors](#8-common-errors)
9. [Limitations](#9-limitations)
10. [Related documents](#10-related-documents)

## 1. Where properties are set

Server properties are stored in the file:

```text
$ALTIBASE_HOME/conf/altibase.properties
```

The format is `NAME = value`, one setting per line. Names are case-insensitive,
and lines starting with `#` are comments. Sizes accept the `K`, `M`, and `G`
suffixes:

```ini
PORT_NO = 20300
MEM_MAX_DB_SIZE = 2G
```

In path properties, `?` is replaced with `$ALTIBASE_HOME`:

```ini
MEM_DB_DIR = ?/dbs
LOG_DIR = ?/logs
SERVER_MSGLOG_DIR = ?/trc
```

Some properties are fixed when the database is created and cannot be changed
later. Others are changed in the file and applied after a restart. A third group
can be changed on a running server. The "ALTER SYSTEM" column of the property
table in the
[reference](../reference/configuration.md#a3-parameters-in-alphabetical-order)
shows which group a property belongs to.

## 2. Checking a value

The current value of a property on a running server:

```sql
SELECT NAME, VALUE1, MIN, MAX
FROM V$PROPERTY
WHERE NAME = 'QUERY_TIMEOUT';
```

`VALUE1` is the effective value, and `MIN` and `MAX` are the allowed range.
Properties with several values use `VALUE2`…`VALUE8`, for example a list of
directories.

To check that a value came from the file, inspect it before starting the
server:

```bash
grep -n '^QUERY_TIMEOUT' "$ALTIBASE_HOME/conf/altibase.properties"
```

## 3. Changing on a running server

If a property supports `ALTER SYSTEM`, the new value is applied without a
restart:

```sql
ALTER SYSTEM SET QUERY_TIMEOUT = 300;
```

Check the result:

```sql
SELECT NAME, VALUE1
FROM V$PROPERTY
WHERE NAME = 'QUERY_TIMEOUT';
```

`ALTER SYSTEM SET` changes the value only in the running process and does not
write it to `altibase.properties`. After a restart, the value from the file
applies again. To keep the change, update the file at the same time.

The command is available starting from the `PROCESS` phase. Properties needed
before the database is opened can be changed in that phase before moving to
`CONTROL`.

## 4. Changing with a restart

For a property marked "ALTER SYSTEM — no" in the reference, change the file and
restart the server. The procedure:

1. Stop the server:

   ```bash
   server stop
   ```

2. Save a copy of the file and change the line:

   ```bash
   cp "$ALTIBASE_HOME/conf/altibase.properties" \
      "$ALTIBASE_HOME/conf/altibase.properties.before"
   ```

   ```ini
   MAX_CLIENT = 2000
   ```

3. Start the server and wait for startup to complete successfully:

   ```bash
   server start
   grep 'STARTUP Process SUCCESS' "$ALTIBASE_HOME/trc/altibase_boot.log"
   ```

4. Check the value:

   ```sql
   SELECT NAME, VALUE1
   FROM V$PROPERTY
   WHERE NAME = 'MAX_CLIENT';
   ```

`server stop` performs `shutdown immediate`, and `server start` performs
`startup` up to the `SERVICE` phase. The equivalent sequence in isql:

```sql
SHUTDOWN IMMEDIATE;
STARTUP;
```

If startup does not reach `SERVICE`, the cause is written to
`$ALTIBASE_HOME/trc/altibase_boot.log` and
`$ALTIBASE_HOME/trc/altibase_error.log`. Restore the file from the copy and
start the server again.

## 5. Session settings

A property that supports `ALTER SESSION` can be changed for the current
connection only:

```sql
ALTER SESSION SET QUERY_TIMEOUT = 60;
```

The session value does not affect other connections and is not kept after
disconnect. `V$PROPERTY` shows the system value; session values are available
in `V$SESSION` columns, for example `QUERY_TIME_LIMIT`.

## 6. Client settings

Client libraries read environment variables and connection profiles. The
default port when none is specified in the profile:

```bash
export ALTIBASE_PORT_NO=20300
```

Client character set:

```bash
export ALTIBASE_NLS_USE=UTF8
```

Connection profiles are stored in `$ALTIBASE_HOME/conf/altibase_cli.ini`.
Example profile:

```ini
[app]
Server=dbvm.example.com
Port=20300
User=app
Password=secret
DatabaseName=mydb
```

Client settings are applied when a connection is established. After changing a
profile or an environment variable, reconnect; a running session keeps the
previous settings.

## 7. Rolling back a change

If the server becomes unstable after a property change:

1. Stop the server.
2. Restore `altibase.properties` from the copy.
3. Start the server and check the startup log.
4. Verify that the value is back:

   ```sql
   SELECT NAME, VALUE1
   FROM V$PROPERTY
   WHERE NAME = 'MAX_CLIENT';
   ```

For a dynamic property, setting the previous value with `ALTER SYSTEM SET` is
enough. If the change was already lost after a restart, restore the line in the
file.

## 8. Common errors

| Symptom | Cause | Action |
|---|---|---|
| `ERR-0104B` | The property name is not registered. | Check the spelling in the reference. |
| Value rejected | The value is out of range or has the wrong type. | Compare with `MIN` and `MAX` in `V$PROPERTY`. |
| Change does not survive a restart | The property was changed only with `ALTER SYSTEM SET`. | Update the line in `altibase.properties`. |
| Server does not start after editing | A syntax error or an invalid path. | Restore the file from the copy and check the log. |
| Client connects to the wrong server | The profile or `ALTIBASE_PORT_NO` points to another port. | Check the profile and environment variables. |

## 9. Limitations

- Fixed properties are set before database creation; changing them afterwards
  is not allowed.
- `ALTER SYSTEM SET` does not save the value to the file and does not survive a
  restart.
- Not every property supports `ALTER SYSTEM`; the reference marks the
  supported ones.
- Some properties can be changed only in a particular startup phase.
- Client profiles and environment variables apply only to new connections.

## 10. Related documents

- [Configuration](../reference/configuration.md) — the complete property list,
  types, defaults, and ranges.
- [server](../reference/utilities/server.md) — starting and stopping the
  server.
- [isql](../reference/utilities/isql.md) — connection options and commands.
- [Database startup and shutdown](../explanation/startup-shutdown.md) — startup
  phases and shutdown modes.
- [Data dictionary](../reference/data-dictionary.md) — `V$PROPERTY`,
  `V$SESSION`.

[Back to section](README.md) · [Home](../README.md)
