[Back to section](../README.md) · [Home](../../README.md)

# dumplf

Converts the contents of binary log files to text. The records show which
operations were executed in the database; a separate mode collects DML
statistics.

**Required:** Access to the log files.

## Contents

1. [Syntax](#1-syntax)
2. [Options](#2-options)
3. [Example](#3-example)

## 1. Syntax

```text
dumplf {-f log_file} [-t transaction_id] [-s] [-l]
       [-S LSN] [-F path] [-g]
```

## 2. Options

| Option | Purpose |
|---|---|
| `-f` | Log file name. |
| `-t` | Print records of the specified transaction only. |
| `-s` | Do not print record values, only headers. |
| `-l` | Print the table of log types and operation subtypes. |
| `-S` | Collect DML statistics from the given LSN in `file,offset` form (for example, `1,1000` or `0,0`). |
| `-F` | Log directory; used with `-S`. Defaults to `$ALTIBASE_HOME/logs`. |
| `-g` | With `-S`, print separate statistics per table (`TableOID`). |

## 3. Example

Log parsing:

```bash
dumplf -f $ALTIBASE_HOME/logs/logfile0
```

```text
LSN=<0, 0>, COMP: N, ... LT: SMR_LT_FILE_BEGIN< 64 >, SZ: 37 FileNo: 0
LSN=<0, 37>, COMP: Y, ... LT: SMR_LT_TBS_UPDATE< 65 >, SZ: 657 SPACEID: 0
...
```

Each record starts with the LSN — its position in the log.

DML statistics:

```bash
dumplf -S 0,0 -F $ALTIBASE_HOME/logs
```

```text
 [ MMDB Statistics ]
 INSERT = <number>
 UPDATE = <number>
 DELETE = <number>
 COMMIT = <number>
 ROLLBACK = <number>
```

If the file does not exist, the utility prints `The logfile doesn't exist.` and
returns exit code `255`.

[Back to section](../README.md) · [Home](../../README.md)
