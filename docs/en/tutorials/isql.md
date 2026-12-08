[Back to section](README.md) · [Home](../README.md)

# Working in isql

`isql` is the main tool for working with the database. It acts as a command
processor and is used to create and drop databases, administer the DBMS and
restore it.

This lesson covers only the **command processor**: connecting to the
database, queries and isql commands, output formatting, variables, history,
scripts and files.
Creating and dropping databases, administration and recovery are described in
the reference `reference/sql/ddl.md`, `reference/utilities/isql.md` and in the
`how-to/` section.

The example runs in the container from the [quick start](quick-start.md).

## Contents

1. [Starting the container](#1-starting-the-container)
2. [Startup help](#2-startup-help)
3. [Connecting](#3-connecting)
4. [Command help](#4-command-help)
5. [Table for the examples](#5-table-for-the-examples)
6. [Metadata](#6-metadata)
7. [Output formatting](#7-output-formatting)
8. [Session variables](#8-session-variables)
9. [History and command replay](#9-history-and-command-replay)
10. [Saving output to a file](#10-saving-output-to-a-file)
11. [Scripts](#11-scripts)
12. [Finishing work](#12-finishing-work)

## 1. Starting the container

We need an OS shell inside the container, so we use `shell` mode:

```bash
docker run --name dbvm-isql -it --rm -e MODE=shell -u altibase registry.dbvm.com/dbvm-astralinux-2.12.46
```

The flags of the command:

- `run` — create and start the container;
- `--name dbvm-isql` — container name;
- `-it` — interactive mode with a terminal;
- `--rm` — remove the container on exit;
- `-e MODE=shell` — open an OS shell after the database starts; the value is
  case-sensitive;
- `-u altibase` — user inside the container;
- the last argument is the image name.

> **Warning:** the `--rm` flag removes the container on exit, along with the
> data created inside it. This is acceptable for a demo; to keep the data, run
> the container without `--rm`.

## 2. Startup help

The `-h` option prints help on startup options without connecting to a
database:

```bash
isql -h
```

```text
=====================================================================
                         ISQL HELP Screen
=====================================================================
  Usage   : isql [-h]
                 [-s server_name]
                 [-port port_no]
                 ( [-u user_name] [-p password] | [/NOLOG] )
                 ...
            -h  : This screen
            -s  : Specify server name to connect
```

The full list of options is in the [reference](../reference/utilities/isql.md).

## 3. Connecting

At the shell prompt, connect to the local database as `SYS`:

```bash
isql -s localhost -u sys -p manager
```

The options of the command:

- `-s localhost` — server name or IP address; `localhost` is the server inside
  the container;
- `-u sys` — database user name;
- `-p manager` — user password.

```text
Altibase CE Client Query utility.
Release Version 7.3.0.0.0
ISQL_CONNECTION = TCP, SERVER = localhost, PORT_NO = 20300
iSQL>
```

All following commands are entered at the `iSQL>` prompt, not in the OS shell.

## 4. Command help

`HELP INDEX;` lists the isql commands:

```sql
HELP INDEX;
```

```text
/               EXIT            PREFETCHROWS
@               EXPLAINPLAN     QUERYLOGGING
ALTER           FEEDBACK        QUIT
ASYNCPREFETCH   FOREIGNKEYS     ROLLBACK
AUTOCOMMIT      FULLNAME        SAVE
...
```

A session ends with `EXIT;`, `QUIT;` or `EXIT` without a semicolon — all forms
are accepted.

## 5. Table for the examples

Create a small table and insert two rows — it will be used in the following
sections:

```sql
CREATE TABLE isql_demo (id INTEGER, name VARCHAR(20));
INSERT INTO isql_demo VALUES (1, 'alpha');
INSERT INTO isql_demo VALUES (2, 'beta');
COMMIT;
```

```text
Create success.
1 row inserted.
1 row inserted.
Commit success.
```

A query ends with a semicolon:

```sql
SELECT * FROM isql_demo;
```

```text
ID          NAME
---------------
1           alpha
2           beta
2 rows selected.
```

A performance view is queried the same way:

```sql
SELECT PRODUCT_VERSION FROM V$VERSION;
```

```text
PRODUCT_VERSION
---------------
7.3.0.0.0
1 row selected.
```

## 6. Metadata

`DESC` shows the columns of a table and its storage attributes:

```sql
DESC isql_demo;
```

```text
[ TABLESPACE : SYS_TBS_MEM_DATA ]
[ ATTRIBUTE ]
------------------------------------------------------------------------------
NAME                                     TYPE                        IS NULL
------------------------------------------------------------------------------
ID                                       INTEGER         FIXED
NAME                                     VARCHAR(20)     FIXED
ISQL_DEMO has no index
ISQL_DEMO has no primary key
```

`TAB` lists the objects in the current database:

```sql
SELECT * FROM TAB;
```

```text
USER NAME    TABLE NAME      TYPE
-----------  --------------  ------------
SYSTEM_      DBA_USERS_      SYSTEM TABLE
SYSTEM_      SYS_AUDIT_      SYSTEM TABLE
SYS          ISQL_DEMO       TABLE
...
```

Performance views are listed by `V$TAB`:

```sql
SELECT * FROM V$TAB;
```

```text
TABLE NAME          TYPE
------------------  ----------------
V$ACCESS_LIST       PERFORMANCE VIEW
V$ALLCOLUMN         PERFORMANCE VIEW
V$ARCHIVE           PERFORMANCE VIEW
...
V$XID               PERFORMANCE VIEW
```

## 7. Output formatting

`SET VERTICAL ON` prints each field of a row on its own line:

```sql
SET VERTICAL ON;
SELECT * FROM V$VERSION;
SET VERTICAL OFF;
```

```text
PRODUCT_VERSION         : 7.3.0.0.0
PKG_BUILD_PLATFORM_INFO : <build platform>
PRODUCT_TIME            : <build date>
SM_VERSION              : 7.3.0
META_VERSION            : 9.5.1
PROTOCOL_VERSION        : 7.1.8
REPL_PROTOCOL_VERSION   : 7.4.8

1 row selected.
```

The build platform and date depend on the specific DBVM build.

`SET FEEDBACK OFF` removes the row count line:

```sql
SET FEEDBACK OFF;
SELECT * FROM isql_demo;
SET FEEDBACK ON;
```

```text
ID          NAME
---------------
1           alpha
2           beta
```

`SET TIMING ON` adds the execution time:

```sql
SET TIMING ON;
SELECT * FROM isql_demo;
SET TIMING OFF;
```

```text
ID          NAME
---------------
1           alpha
2           beta
2 rows selected.
elapsed time : 0.00
```

`SET HEADING OFF` removes column headings:

```sql
SET HEADING OFF;
SELECT * FROM isql_demo;
SET HEADING ON;
```

```text
1           alpha
2           beta
2 rows selected.
```

## 8. Session variables

A variable is declared with `VAR`, assigned with `EXECUTE`, and `PRINT` shows
its value:

```sql
VAR v VARCHAR(20);
EXECUTE :v := 'DBVM';
PRINT V;
```

```text
Execute success.
NAME                 TYPE                 VALUE
-------------------------------------------------------
V                    VARCHAR(20)          DBVM
```

## 9. History and command replay

`HISTORY` shows the numbers and text of executed commands:

```sql
HISTORY;
```

```text
5  : SELECT * FROM isql_demo;
6  : SELECT PRODUCT_VERSION FROM V$VERSION;
10 : SET VERTICAL ON;
11 : SELECT * FROM V$VERSION;
...
```

A slash repeats the last command:

```sql
SELECT PRODUCT_VERSION FROM V$VERSION;
/
```

```text
PRODUCT_VERSION
---------------
7.3.0.0.0
1 row selected.
```

## 10. Saving output to a file

`SPOOL` writes everything shown in the session until `SPOOL OFF`:

```sql
SPOOL /tmp/version.txt;
SELECT PRODUCT_VERSION FROM V$VERSION;
SPOOL OFF;
```

```text
Spool start. [/tmp/version.txt]
PRODUCT_VERSION
---------------
7.3.0.0.0
1 row selected.
Spool Stop
```

Inspect the file without leaving the session. The `!` command passes everything
after it to the container shell:

```text
!cat /tmp/version.txt
```

```text
iSQL> SELECT PRODUCT_VERSION FROM V$VERSION;
PRODUCT_VERSION
---------------
7.3.0.0.0
1 row selected.
iSQL> SPOOL OFF;
```

## 11. Scripts

Save the last command to a file and run it from the session with `START`:

```sql
SELECT PRODUCT_VERSION FROM V$VERSION;
SAVE /tmp/version.sql;
START /tmp/version.sql;
```

```text
iSQL> SELECT PRODUCT_VERSION FROM V$VERSION;
PRODUCT_VERSION
---------------
7.3.0.0.0
1 row selected.
iSQL> SAVE /tmp/version.sql;
Save completed.
iSQL> START /tmp/version.sql;
iSQL> SELECT PRODUCT_VERSION FROM V$VERSION;
PRODUCT_VERSION
---------------
7.3.0.0.0
1 row selected.
```

`SAVE` writes the last command to the file; `START` runs the file: the log shows
the same command printed with the prompt after `START`. Let us see what ended up
in the file:

```text
!cat /tmp/version.sql
```

```text
SELECT PRODUCT_VERSION FROM V$VERSION;
```

End the session and run the same script from the shell, writing the result to a file:

```sql
exit;
```

```bash
isql -s localhost -u sys -p manager -f /tmp/version.sql -o /tmp/version.out
cat /tmp/version.out
```

```text
ISQL_CONNECTION = TCP, SERVER = localhost, PORT_NO = 20300
iSQL> SELECT PRODUCT_VERSION FROM V$VERSION;
PRODUCT_VERSION
---------------
7.3.0.0.0
1 row selected.
```

## 12. Finishing work

Exit the container shell:

```bash
exit
```

Next: [shutting down the container](quick-start.md#5-finishing-work-with-the-container).

[Back to section](README.md) · [Home](../README.md)
