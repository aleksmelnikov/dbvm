[Back to section](README.md) · [Home](../../README.md)

# iloader

Command-line utility for exporting DBVM table data to text files and loading data
from files into tables. Data is exchanged through a FORM file that describes the
table structure. Located in `$ALTIBASE_HOME/bin`.

**Required:** A standard DBVM installation.

## Contents

1. [Syntax](#1-syntax)
2. [Connection options](#2-connection-options)
3. [Environment variables](#3-environment-variables)
4. [Modes](#4-modes)
5. [Data options](#5-data-options)
6. [Performance options](#6-performance-options)
7. [LOB data](#7-lob-data)
8. [FORM file](#8-form-file)
9. [Exit codes](#9-exit-codes)
10. [Examples](#10-examples)

## 1. Syntax

The general form is connection options, a mode, then data options.

```text
iloader [-h] [-s server_name] [-u user_name] [-p password]
        [-port port_no] [-silent] [-nst] [-displayquery]
        [-NLS_USE nls_name] [-prefer_ipv6]
        [-ssl_ca file_path | -ssl_capath dir_path]
        [-ssl_cert file_path] [-ssl_key file_path]
        [-ssl_verify] [-ssl_cipher cipher_list]
        { in | out | formout | structout | help }
        [-d data_file ...] [-f form_file] [-T table_name]
        [-F first_row] [-L last_row]
        [-t field_term] [-r row_term] [-e enclosing]
        [-mode append|replace|truncate]
        [-commit commit_unit] [-bad bad_file] [-log log_file]
        [-array count] [-atomic] [-parallel count]
        [-direct [log|nolog]] [-errors count]
        [-replication true|false] [-split count]
        [-readsize size] [-lob option] [-rule csv]
        [-partition] [-dry-run]
        [-prefetch_rows count] [-async_prefetch off|on|auto]
        [-geom WKB]
```

The `in`, `out`, `formout`, `structout` or `help` command must precede the data
options: `-d`, `-f`, `-T`, `-F`, `-L`, `-mode` and others.

Without the `in`, `out`, `formout` or `structout` command, the utility starts in
interactive mode and displays the `iLoader>` prompt. The same commands and options
can be used there; enter `exit` or `quit` to leave.

## 2. Connection options

These options set the server connection and the exchange character set.

| Option | Purpose |
|---|---|
| `-h` | Show help. |
| `-s server_name` | Server name or IP address. An IPv6 address must be enclosed in square brackets. |
| `-u user_name` | Database user name. |
| `-p password` | Database user password. |
| `-port port_no` | Server port for TCP connections. |
| `-silent` | Do not print the copyright notice and other non-critical messages. |
| `-nst` | Do not print elapsed time. |
| `-displayquery` | Show SQL statements, including conditions and hints from the FORM file. |
| `-NLS_USE nls_name` | Data character set for loading and unloading. |
| `-prefer_ipv6` | Resolve the server name to IPv6 first, then fall back to IPv4. |
| `-ssl_ca`, `-ssl_capath` | Certificate authority certificate or directory. |
| `-ssl_cert`, `-ssl_key` | Client certificate and private key. |
| `-ssl_verify` | Verify the certificate received from the server. |
| `-ssl_cipher` | SSL cipher list. |

If `-s`, `-u` or `-p` is omitted, the utility prompts for the corresponding value.

## 3. Environment variables

These variables provide defaults when the command line omits an option.

| Variable | Purpose |
|---|---|
| `ALTIBASE_HOME` | Client or server installation directory; required by the utility. |
| `ALTIBASE_PORT_NO` | Default server port. |
| `ALTIBASE_SSL_PORT_NO` | Server port for SSL/TLS connections. |
| `ALTIBASE_NLS_USE` | Default data character set. |
| `ISQL_CONNECTION` | Connection protocol: `TCP`, `UNIX`, `IPC`, `IPCDA`, `SSL`, `IB`. |
| `ILO_DATEFORM` | Default date format; overrides the global `DATEFORM` directive in the FORM file, but a per-column format takes precedence. |

Port and character set are resolved in the following order: command-line option →
environment variable → `altibase.properties` → built-in default.

## 4. Modes

The mode selects the operation that the utility performs on a table and data files.

| Mode | Action |
|---|---|
| `in` | Load data from a file into a table. |
| `out` | Export table data to a file. |
| `formout` | Create a FORM file from a table structure. |
| `structout` | Create a table structure for a client application. |
| `help` | Show help. |

## 5. Data options

These options define the files, table and record format used for data exchange.

| Option | Purpose |
|---|---|
| `-d data_file ...` | Data file. In `in` mode, up to 32 files can be specified; they are loaded in order. In `out` mode, the file is created or overwritten. |
| `-f form_file` | FORM file. Required for `in` and `out`; created by `formout`. |
| `-T table_name` | Table name for `formout`, `structout` and `-partition`. Ignored in `in` and `out` mode because the table is specified in the FORM file. |
| `-F first_row` | First row to load; default is 1. `in` mode only. |
| `-L last_row` | Last row to load; default is the last row in the file. `in` mode only. |
| `-t field_term` | Field delimiter; default is `,`. `%t` (tab), `%n` (newline) and `%r` (carriage return) are supported. |
| `-r row_term` | Row delimiter; default is a newline. |
| `-e enclosing` | Character or string that encloses fields. |
| `-mode mode` | Load mode: `append` adds rows (default), `replace` deletes existing rows with `DELETE`, `truncate` clears the table with `TRUNCATE`. |
| `-bad bad_file` | File for rows that could not be loaded. `stdout` or `stderr` can be specified. |
| `-log log_file` | Log file: start and end time, processed and failed row counts, and errors. `stdout` or `stderr` can be specified. |
| `-errors count` | Maximum number of errors in `in` mode; default is 50, and `0` removes the limit. |
| `-replication true\|false` | Control replication during loading. Default is `true`; `false` disables replication while data is loaded. |
| `-split count` | Split exported data into files of `count` rows. `out` mode only; files are named `<file>0`, `<file>1`, and so on. |
| `-partition` | For a partitioned table: a separate FORM file per partition in `formout`; in `in` and `out` modes the partition name is added to `INSERT`/`SELECT`. The name comes from the FORM file. |
| `-dry-run` | Read and validate data without inserting rows into the table. |
| `-rule csv` | Apply CSV rules: fields are separated by commas, rows by newlines, and values may be enclosed in double quotes. Cannot be combined with `-t` or `-e`. |
| `-flock true\|false` | Lock the data file; default is `false`. Return code `-3` is possible only with `true`. |

## 6. Performance options

These options control batching, commits and parallelism.

| Option | Purpose |
|---|---|
| `-array count` | Number of rows sent in one batch. Default is 1, except with `-direct` without `-array`, where the maximum batch size is used. |
| `-commit commit_unit` | Number of rows per commit; default is 1000. `0` commits after all rows are loaded, `1` commits after each row. |
| `-atomic` | Use Atomic Array INSERT. Requires `-array`; not supported for tables with LOB columns and only for `in` mode. |
| `-parallel count` | Number of parallel threads, from 1 to 32; default is 1. Export creates several files. |
| `-direct [log\|nolog]` | Direct-Path INSERT for a disk table. Default is `log`. `nolog` requires a table backup: if an error occurs, the data cannot be recovered. |
| `-readsize size` | File read block size in `in` mode; default is 1 MiB. |
| `-prefetch_rows count` | Number of rows fetched from the database at a time during export; default is 0, the maximum packet size. |
| `-async_prefetch off\|on\|auto` | Asynchronous prefetch during export; default is `off`. |
| `-geom WKB` | Use the WKB format for geometry data. |

If a LOB column is present, `-array`, `-parallel`, `-atomic` and `-direct` are
ignored, `-array` and `-parallel` are set to 1, and `-commit` is forced to 1.

## 7. LOB data

These options describe how large objects are stored and transferred.

The `-lob` option controls how LOB columns are handled. It can be specified
multiple times, with a separate value each time:

| Value | Purpose |
|---|---|
| `use_lob_file=yes\|no` | Store LOB data in external files. |
| `lob_file_size=size` | Maximum size of one LOB file, for example `1.5G`. |
| `use_separate_files=yes\|no` | Store each LOB value in a separate file. |
| `lob_indicator=text` | LOB indicator in the data file; default is `%%`. |

## 8. FORM file

A FORM file describes the table structure and value conversion rules; it is
created by `formout`. Example:

```text
table employees
{
"ID" integer;
"NAME" varchar (20);
}
DATA_NLS_USE=US7ASCII
```

The following directives can be added to a FORM file:

| Directive | Purpose |
|---|---|
| `SEQUENCE sequence_name column_name [NEXTVAL\|CURRVAL]` | Fill a column with sequence values. |
| `DATEFORM format` | Date format for all `DATE` columns. |
| `date DATEFORM "format"` | Date format for a single column. |
| `DOWNLOAD CONDITION "WHERE condition" [HINT "hint"]` | Condition and hint for the export query; `WHERE` is required inside the quotes. |
| `NCHAR_UTF16=YES\|NO` | Encode national characters in UTF-16BE; default is `NO`. `formout` adds `YES` when `NCHAR`/`NVARCHAR` columns are present. |
| `ADD DEFAULT`, `ADD NULL`, `ADD YYYYMMDD[HHMISS]` | Fill a missing `TIMESTAMP` value. |
| `SKIP DEFAULT`, `SKIP NULL`, `SKIP YYYYMMDD[HHMISS]` | Ignore the `TIMESTAMP` value from the file and substitute a new one. |

## 9. Exit codes

These codes report the result for use in scripts.

| Code | Meaning |
|---|---|
| `0` | Success. |
| `-1` | General error. |
| `-2` | Loading completed, but some rows were not loaded. |
| `-3` | Failed to acquire the file lock (only with `-flock true`). |

## 10. Examples

This section contains typical commands for creating a FORM file, exporting and
loading data.

Create a FORM file and export data:

```bash
iloader -s localhost -u sys -p manager formout -T employees -f employees.fmt
iloader -s localhost -u sys -p manager out -f employees.fmt -d employees.dat
```

Load data, replacing the table contents and writing a log:

```bash
iloader -s localhost -u sys -p manager in -f employees.fmt -d employees.dat \
  -mode replace -log employees.log -bad employees.bad
```

Load a CSV file with batch inserts:

```bash
iloader -s localhost -u sys -p manager in -f employees.fmt -d employees.csv \
  -rule csv -array 1000 -commit 100
```

[Back to section](README.md) · [Home](../../README.md)
