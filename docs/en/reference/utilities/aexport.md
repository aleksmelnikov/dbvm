[Back to section](README.md) · [Home](../../README.md)

# aexport

Utility for migrating logical structure and data between DBVM databases. `aexport`
generates SQL scripts for objects, shell scripts to run them, and iLoader scripts
for exporting and importing data. Located in `$ALTIBASE_HOME/bin`.

**Required:** The `DBMS_METADATA` package in the database, the `aexport.properties` file, connection details and free disk space.

## Contents

1. [Syntax](#1-syntax)
2. [Command-line options](#2-command-line-options)
3. [Environment variables](#3-environment-variables)
4. [Modes](#4-modes)
5. [Preparation](#5-preparation)
6. [`aexport.properties` settings](#6-aexportproperties-settings)
7. [Migration sequence](#7-migration-sequence)
8. [Examples](#8-examples)

## 1. Syntax

The general form includes connection options, a mode and a target server.

```text
aexport [-h] [-s server_name] [-u user_name] [-p password]
        [-port port_no] [-NLS_USE nls_name]
        [-tserver target_name] [-tport target_port]
        [-object owner.object[,owner.object...]]
        [-prefer_ipv6]
        [-ssl_ca file_path | -ssl_capath dir_path]
        [-ssl_cert file_path] [-ssl_key file_path]
        [-ssl_verify] [-ssl_cipher cipher_list]
```

Connection options and the mode are specified on the command line. Other settings
are read from `$ALTIBASE_HOME/conf/aexport.properties`.

## 2. Command-line options

These options set the source connection and the export mode.

| Option | Purpose |
|---|---|
| `-h` | Show help. |
| `-s server_name` | Source server name or IP address. An IPv6 address must be enclosed in square brackets. |
| `-u user_name` | Database user name. Must be `SYS` for full database mode. |
| `-p password` | Database user password. |
| `-port port_no` | Source server port. |
| `-NLS_USE nls_name` | Data character set for export and import. |
| `-tserver target_name` | Target server name or IP address written to the generated scripts. |
| `-tport target_port` | Target server port written to the generated scripts. |
| `-object owner.object` | Export the specified objects. Separate multiple objects with commas. |
| `-prefer_ipv6` | Resolve the server name to IPv6 first, then fall back to IPv4. |
| `-ssl_ca`, `-ssl_capath` | Certificate authority certificate or directory. |
| `-ssl_cert`, `-ssl_key` | Client certificate and private key. |
| `-ssl_verify` | Verify the certificate received from the server. |
| `-ssl_cipher` | SSL cipher list. |

If `-s`, `-u` or `-p` is omitted, the utility prompts for it. If `-tserver` and
`-tport` are omitted, the generated scripts use the source server and port.

## 3. Environment variables

These variables provide defaults when the command line omits an option.

| Variable | Purpose |
|---|---|
| `ALTIBASE_HOME` | Client or server installation directory; required by the utility. |
| `ALTIBASE_PORT_NO` | Default source server port. |
| `ALTIBASE_SSL_PORT_NO` | Source server port for SSL/TLS. |
| `ALTIBASE_NLS_USE` | Default data character set. |
| `ISQL_CONNECTION` | Connection protocol: `TCP` or `SSL`. |
| `ALTIBASE_UT_FILE_PERMISSION` | Permissions for created files. |
| `AEXPORT_FILE_PERMISSION` | Permissions for created files; overrides `ALTIBASE_UT_FILE_PERMISSION`. |

Port: command-line option → `ALTIBASE_PORT_NO`/`ALTIBASE_SSL_PORT_NO` →
`PORT_NO`/`SSL_PORT_NO` in `altibase.properties` → interactive prompt with
default `20300`. Character set: `-NLS_USE` → `ALTIBASE_NLS_USE` → `NLS` in
`aexport.properties` → database character set from `V$NLS_PARAMETERS`
(`NLS_CHARACTERSET`).

## 4. Modes

The mode determines which objects and data are exported.

| Mode | How to start | What is exported |
|---|---|---|
| Full database | `-u sys` without `-object` | All users, roles, privileges, tablespaces, schema objects and data. |
| User schema | `-u user_name` without `-object` | All objects owned by the specified user. Available to `SYS` and to that user. |
| Objects | `-object owner.object[, ...]` | The specified objects; all objects must belong to the same owner. Available to `SYS` and to the object owner. |

Full database mode creates `ALL_CRT_*.sql` and `ALL_EXE_STATS.sql` files. User
schema mode creates `<USER>_CRT_*.sql` files, and object mode creates
`<USER>_<OBJECT>_CRT.sql` files.

Object mode exports object definitions; data export is performed in schema or
full database mode.

## 5. Preparation

Before running the utility, make sure the metadata package is installed and the properties file exists.

`aexport` requires:

1. The `DBMS_METADATA` package in the database. Without it, the utility fails
   with `DBMS_METADATA package does not exist`. `aexport` does not generate the
   `CREATE` statements itself: it obtains them through `DBMS_METADATA.GET_DDL`,
   `GET_DEPENDENT_DDL`, `GET_USER_DDL` and `GET_STATS_DDL`. At startup it checks
   that `SYSTEM_.SYS_PACKAGES_` contains a valid specification and body of this
   package.
2. The file `$ALTIBASE_HOME/conf/aexport.properties`. An installation contains
   only the sample `aexport.properties.sample`; copy and rename it:

   ```bash
   cp $ALTIBASE_HOME/conf/aexport.properties.sample \
      $ALTIBASE_HOME/conf/aexport.properties
   ```

A user other than `SYS` needs the `CREATE TABLE` privilege because `aexport`
creates temporary tables to analyze object dependencies. Do not run multiple
`aexport` instances at the same time.

## 6. `aexport.properties` settings

These settings define the operation, export contents and generated script options.

| Setting | Purpose |
|---|---|
| `OPERATION = OUT\|IN` | `OUT` creates scripts and exports data; `IN` runs previously generated import scripts. |
| `EXECUTE = ON\|OFF` | In `OUT` mode: `ON` runs the generated scripts immediately, `OFF` only creates them. In `IN` mode, scripts always run. `ON` cannot be combined with `USER_PASSWORD`. |
| `TWO_PHASE_SCRIPT = ON\|OFF` | `ON` groups object creation into `ALL_OBJECT.sql` and constraint creation into `ALL_OBJECT_CONSTRAINTS.sql`. |
| `INVALID_SCRIPT = ON\|OFF` | Put invalid views and procedures into a separate `INVALID.sql`. |
| `INDEX = ON\|OFF` | Controls creation of indexes in the target database by a separate script after data load; requires `ISQL_INDEX` other than `ISQL`. Index DDL is always written to `<USER>_CRT_INDEX.sql`, including with `OFF`; with `OFF`, `run_is_index.sh` is not executed. |
| `DROP = ON\|OFF` | Add `DROP` statements for existing objects. Always `OFF` in object mode. |
| `VIEW_FORCE = ON\|OFF` | Create views even when dependent objects are missing. |
| `USER_PASSWORD = password` | Password for created users. If omitted, the utility prompts for passwords. |
| `NLS = charset` | Data character set when not specified by `-NLS_USE` or an environment variable. |
| `CRT_TBS_USER_MODE = ON\|OFF` | In user schema mode, export tablespaces associated with the user. |
| `COLLECT_DBMS_STATS = ON\|OFF` | Export table, column and index statistics. |
| `ILOADER_PARTITION = ON\|OFF` | Generate separate iLoader commands for each partition of a partitioned table. |
| `ILOADER_FIELD_TERM`, `ILOADER_ROW_TERM` | Field and row delimiters in data files. |
| `ILOADER_ARRAY`, `ILOADER_COMMIT`, `ILOADER_PARALLEL`, `ILOADER_ERRORS` | iLoader `-array`, `-commit`, `-parallel` and `-errors` settings. |
| `ILOADER_ASYNC_PREFETCH = OFF\|ON\|AUTO` | Asynchronous iLoader prefetch during export. |
| `ILOADER_GEOM_FORMAT = WKB` | Spatial data format; only `WKB` is supported. |
| `SSL_ENABLE = ON\|OFF` | Use SSL when connecting to the target database in generated scripts. |
| `SSL_CA`, `SSL_CAPATH`, `SSL_CERT`, `SSL_KEY`, `SSL_CIPHER`, `SSL_VERIFY` | SSL settings for the target database. |

Script names can also be changed with `ISQL`, `ISQL_CON`, `ISQL_INDEX`,
`ISQL_FOREIGN_KEY`, `ISQL_REPL`, `ISQL_REFRESH_MVIEW`, `ISQL_JOB`,
`ISQL_ALT_TBL`, `ILOADER_OUT` and `ILOADER_IN`.

In `OPERATION = IN` mode, the utility does not connect to a database: it runs
the scripts in the current directory that were generated earlier in `OUT` mode.
The `-s`, `-u` and `-p` options are not used in this mode. `EXECUTE = OFF` does
not prevent script execution in `IN` mode.

## 7. Migration sequence

Migration has two stages: export from the source and import into the target.

1. Generate scripts and export data from the source database:

   ```bash
   aexport -s localhost -u sys -p manager
   sh run_il_out.sh
   ```

2. Copy the SQL scripts, shell scripts and `.fmt`, `.dat` and `.log` files to the
   target system.
3. Create the schema in the target database and load the data:

   ```bash
   sh run_is.sh
   sh run_il_in.sh
   ```

4. With `TWO_PHASE_SCRIPT = OFF`, run the remaining scripts:

   ```bash
   sh run_is_refresh_mview.sh
   sh run_is_index.sh
   sh run_is_fk.sh
   sh run_is_repl.sh
   sh run_is_job.sh
   sh run_is_alt_tbl.sh
   ```

   With `TWO_PHASE_SCRIPT = ON`, run `sh run_is_con.sh` instead of the separate
   index, foreign key, trigger, replication, materialized view refresh, job and
   `ALTER TABLE` scripts.

`run_is.sh` runs the schema creation scripts; with `DROP = ON`, those scripts
drop existing objects. Do not run it against the source database. Before loading,
check that the directory contains no non-empty `.bad` files; inspect them and the
corresponding `.log` files before retrying the load.

## 8. Examples

The examples show a full database export, a schema export and an object export.

Export a full database:

```bash
aexport -s localhost -u sys -p manager
sh run_il_out.sh
```

Export a user schema:

```bash
aexport -s localhost -u app -p app_password
```

Export individual objects:

```bash
aexport -s localhost -u app -p app_password \
  -object app.orders,app.order_items,app.v_orders
```

Export with an explicit target server:

```bash
aexport -s source_host -u sys -p manager -tserver target_host -tport 20300
```

[Back to section](README.md) · [Home](../../README.md)
