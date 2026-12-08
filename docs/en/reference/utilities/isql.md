[Back to section](README.md) · [Home](../../README.md)

# isql

Interactive command-line utility for connecting to DBVM, executing SQL, managing
the session, viewing system information and administering the DBMS. Located in
`$ALTIBASE_HOME/bin`.

**Required:** The `ALTIBASE_HOME` environment variable and access to a DBVM server.

## Contents

1. [Syntax](#1-syntax)
2. [Command-line options](#2-command-line-options)
3. [Environment variables](#3-environment-variables)
4. [Commands](#4-commands)
    - [4.1. Connecting and disconnecting from the server](#41-connecting-and-disconnecting-from-the-server)
    - [4.2. Server startup and shutdown](#42-server-startup-and-shutdown)
    - [4.3. Files and scripts](#43-files-and-scripts)
    - [4.4. Metadata](#44-metadata)
    - [4.5. Output formatting](#45-output-formatting)
    - [4.6. Session settings](#46-session-settings)
    - [4.7. Variables and prepared statements](#47-variables-and-prepared-statements)
5. [Examples](#5-examples)

## 1. Syntax

The general form includes connection, session and script startup options.

```text
isql [-h] [-s server_name] [-port port_no]
     ([-u user_name] [-p password] | [/NOLOG])
     [-sysdba] [-keep_sysdba]
     [-unixdomain-filepath file_path] [-ipc-filepath file_path]
     [-silent]
     [-f in_file_name [param1 [param2] ...]] [-o out_file_name]
     [-NLS_USE nls_name] [-NLS_NCHAR_LITERAL_REPLACE 0|1]
     [-prefer_ipv6] [-TIME_ZONE timezone]
     [-ssl_ca CA_file_path | -ssl_capath CA_dir_path]
     [-ssl_cert certificate_file_path] [-ssl_key key_file_path]
     [-ssl_verify] [-ssl_cipher cipher_list]
```

Option names are case-insensitive.

## 2. Command-line options

Options are specified in the OS shell directly after the utility name, for example `isql -s localhost -u sys`.

| Option | Purpose |
|---|---|
| `-h` | Show the startup help. |
| `-s server_name` | Server name or IP address. An IPv6 address is enclosed in square brackets, for example `[::1]`. |
| `-port port_no` | Port for TCP, IPC or IPCDA connections. |
| `-u user_name` | Database user name. |
| `-p password` | Database user password. |
| `/NOLOG` | Start without connecting to a database. |
| `-sysdba` | Connect as `SYS` in SYSDBA mode, including to an idle instance in order to start it. |
| `-keep_sysdba` | Do not reconnect to a normal session after an administrative command; stay in SYSDBA mode. |
| `-unixdomain-filepath file_path` | Unix socket file path when the client and server use different `ALTIBASE_HOME` values. |
| `-ipc-filepath file_path` | IPC socket file path when the client and server use different `ALTIBASE_HOME` values. |
| `-silent` | Suppress non-critical messages, including the copyright notice. |
| `-f in_file_name [param1 ...]` | Run a script immediately after startup; parameters are substituted into script variables when `SET DEFINE ON` is set. |
| `-o out_file_name` | Write execution results to a file. An existing file is overwritten. |
| `-NLS_USE nls_name` | Character set for data input and output. |
| `-NLS_NCHAR_LITERAL_REPLACE 0\|1` | Conversion of `N`-prefixed literals: `0` — convert, `1` — do not convert. |
| `-prefer_ipv6` | When resolving a server name, try IPv6 first, then IPv4. |
| `-TIME_ZONE timezone` | Client time zone: a name (`Europe/Moscow`), abbreviation (`MSK`) or offset (`+03:00`, Moscow time); `DB_TZ` uses the database time zone. |
| `-ssl_ca`, `-ssl_capath` | Certificate authority certificate or certificate directory. |
| `-ssl_cert`, `-ssl_key` | Client certificate and private key. |
| `-ssl_verify` | Verify the certificate received from the server. |
| `-ssl_cipher` | Cipher list for SSL. |

If `-s`, `-u` or `-p` is omitted, iSQL prompts for the missing values
interactively.

## 3. Environment variables

Environment variables provide default values for connection, character set and output formatting. They apply when the corresponding option is not specified on the command line.

| Variable | Purpose |
|---|---|
| `ALTIBASE_HOME` | Client or server installation directory; required for iSQL. |
| `ALTIBASE_PORT_NO` | Default server port. |
| `ALTIBASE_SSL_PORT_NO` | Server port for SSL/TLS connections. |
| `ALTIBASE_NLS_USE` | Character set for data input and output. |
| `ALTIBASE_NLS_NCHAR_LITERAL_REPLACE` | Conversion of `N`-prefixed literals: `0` — convert, `1` — do not convert. |
| `ISQL_CONNECTION` | Connection protocol: `TCP`, `UNIX`, `IPC`, `IPCDA`, `SSL`, `IB`. Default is `TCP`. |
| `ISQL_BUFFER_SIZE` | Size of the query buffer. |
| `ISQL_EDITOR` | Editor invoked by the `EDIT` command. |
| `ALTIBASE_DATE_FORMAT` | Date output format; if unset, the server's `DEFAULT_DATE_FORMAT` property is used (default `DD-MON-RRRR`). |
| `ALTIBASE_IPC_FILEPATH` | IPC socket path when `ALTIBASE_HOME` values differ. |
| `ALTIBASE_IPCDA_FILEPATH` | IPCDA socket path when `ALTIBASE_HOME` values differ. |
| `ALTIBASE_TIME_ZONE` | Client time zone. |
| `ALTIBASE_UT_FILE_PERMISSION` | Permissions for files created by `aexport`, `iloader` and `isql`; default is `666`. |
| `ISQL_FILE_PERMISSION` | Permissions for files created by iSQL; overrides `ALTIBASE_UT_FILE_PERMISSION`. |
| `PATH` | Must contain `$ALTIBASE_HOME/bin`. |

For settings with multiple sources, the general precedence is: command-line
option → environment variable → `altibase.properties` → built-in default. iSQL
reads only `PORT_NO` (or the matching SSL/IPCDA port) and `NLS_USE` from
`altibase.properties`; other settings come only from the command line,
environment variables or interactive input.

For example, port: `-port` → `ALTIBASE_PORT_NO` → `PORT_NO`; character set:
`-NLS_USE` → `ALTIBASE_NLS_USE` → `NLS_USE`; time zone: `-TIME_ZONE` →
`ALTIBASE_TIME_ZONE` → database time zone.

Valid `NLS_USE` values: `US7ASCII`, `KO16KSC5601`, `MS949`, `BIG5`, `GB231280`,
`MS936`, `UTF8`, `SHIFTJIS`, `MS932`, `EUCJP`.

## 4. Commands

Commands are entered at the iSQL prompt after connecting to the database, not in the OS shell. A command is normally terminated with a semicolon; the same commands can be run from a script with `START`.

### 4.1. Connecting and disconnecting from the server

These commands control connecting, switching users and disconnecting from the server.

| Command | Action |
|---|---|
| `EXIT;`, `QUIT;` | Exit iSQL. |
| `CONNECT [user/password] [NLS=charset] [AS SYSDBA];` | Connect as another user, change the character set or enter SYSDBA mode. |
| `DISCONNECT;` | End the current session and disconnect from the server. |

### 4.2. Server startup and shutdown

These commands start and stop the server instance.

| Command | Action |
|---|---|
| `STARTUP [PROCESS\|CONTROL\|META\|SERVICE\|DOWNGRADE];` | Start the server up to the specified phase; `STARTUP;` without an argument is also valid. |
| `SHUTDOWN [NORMAL\|IMMEDIATE\|ABORT\|EXIT];` | Shut down the server in the specified mode. |

Administrative commands are executed in SYSDBA mode (`-sysdba`).

### 4.3. Files and scripts

These commands run scripts, manage the command buffer and write output to a file.

| Command | Action |
|---|---|
| `START file_name;`, `@file_name;` | Execute a script. |
| `@@file_name;` | Execute a script from the directory of the calling script. |
| `SPOOL file_name;` | Start writing results to a file. |
| `SPOOL OFF;` | Stop writing. |
| `SAVE file_name;` | Save the last buffered command to a file. |
| `LOAD file_name;` | Load the first command from a file into the buffer. |
| `ED[IT] [file_name];` | Open the editor for the last command or for a file. |
| `2ED[IT];`, `2 ED[IT];` | Open the command with the given history number. |
| `SET QUERYLOGGING ON\|OFF;` | Enable or disable logging of DML to `$ALTIBASE_HOME/trc/isql_query.log`. |
| `HISTORY;`, `H;` | Show the command history. |
| `/` | Re-execute the most recent command. |
| `2/` | Execute the command with the given history number. |
| `! shell_command` | Execute an OS command. |
| `HELP;`, `HELP INDEX;`, `HELP command;` | Help on iSQL and its commands. |

### 4.4. Metadata

iSQL provides a way to view metadata. Metadata is data from the database system
dictionaries: definitions of tables, columns, indexes, views, users and other
objects.

| Command | Action |
|---|---|
| `DESC table_name;` | Show table column definitions. |
| `SELECT * FROM TAB;` | List tables of the current user. |
| `SELECT * FROM V$TAB;` | List performance views. |

### 4.5. Output formatting

These settings control output width, format and content.

| Command | Action |
|---|---|
| `SET LINESIZE n;` | Output line width, from 10 to 32767; default is 80. |
| `SET PAGESIZE n;` | Rows per result page; `0` prints all rows; default is 0. |
| `SET LOBSIZE n;` | Number of LOB characters to display; default is 80. |
| `SET LOBOFFSET n;` | Offset when displaying LOB values; default is 0. |
| `SET FEEDBACK ON\|OFF\|n;` | Show the result row count when it is at least `n`; `ON` equals 1 and `OFF` equals 0; default is 1. |
| `SET HEADING ON\|OFF;` | Show column headings; default is `ON`. |
| `SET COLSIZE n;` | Display width for `CHAR` and `VARCHAR`. |
| `SET NUMWIDTH n;` | Numeric display width; default is 11. |
| `SET NUMFORMAT format;` | Numeric display format. |
| `SET VERTICAL ON\|OFF;` | Print each row vertically; default is `OFF`. |
| `SET TIMING ON\|OFF;` | Show query execution time; default is `OFF`. |
| `SET TIMESCALE SEC\|MILSEC\|MICSEC\|NANSEC;` | Execution time unit. |
| `COLUMN column [option];`, `CLEAR COLUMNS;` | Configure or reset column formatting. |
| `SHOW ALL;` | Show all output settings. |
| `SHOW setting;` | Show a specific setting. |

### 4.6. Session settings

These settings control script execution, `DESC` output, the prompt and automatic transaction commit.

| Command | Action |
|---|---|
| `SET TERM ON\|OFF;` | Show script execution results; default is `ON`. |
| `SET ECHO ON\|OFF;` | Show commands from the executed script; default is `ON`. |
| `SET DEFINE ON\|OFF;` | Substitute script variables; default is `OFF`. |
| `SET VERIFY ON\|OFF;` | Show SQL before and after substitution; default is `ON`. |
| `SET CHKCONSTRAINTS ON\|OFF;` | Show CHECK constraints in `DESC`; default is `OFF`. |
| `SET FOREIGNKEYS ON\|OFF;` | Show foreign keys in `DESC`; default is `OFF`. |
| `SET PARTITIONS ON\|OFF;` | Show partitions in `DESC`; default is `OFF`. |
| `SET SQLP[ROMPT] text;` | Set the iSQL prompt. |
| `AUTOCOMMIT ON\|OFF;` | Enable or disable automatic transaction commit. |

### 4.7. Variables and prepared statements

These commands declare variables and run prepared statements and procedures.

| Command | Action |
|---|---|
| `VAR name type;`, `VARIABLE name type;` | Declare a variable. |
| `EXECUTE :var := value;` | Assign a value to a variable. |
| `PRINT VAR[IABLE];`, `PRINT var;` | Show variables or the value of one variable. |
| `PREPARE sql_statement;` | Execute a statement as a prepared statement. |
| `EXECUTE ...;` | Execute a procedure or function. |

## 5. Examples

The examples show connecting, running a query and writing output to a file.

Connect and run a query:

```bash
isql -s localhost -u sys -p manager
```

```sql
SET VERTICAL ON;
SELECT * FROM V$VERSION;
```

Run a script and save the result:

```bash
isql -s localhost -u sys -p manager -f script.sql -o result.txt
```

Write interactive output to a file:

```sql
SPOOL /tmp/tables.txt;
SELECT * FROM TAB;
SPOOL OFF;
```

[Back to section](README.md) · [Home](../../README.md)
