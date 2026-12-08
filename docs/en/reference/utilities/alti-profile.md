[Back to section](README.md) · [Home](../../README.md)

# altiProfile

Utility for analyzing DBVM server profiles. A profile is a binary file in which
the server records executed SQL statements, plans, bind parameters, and session
and system state. `altiProfile` converts a profile to text or builds SQL
statement statistics. Located in `$ALTIBASE_HOME/bin`.

The utility works with `.prof` files and does not analyze `altibase_*.log` text
logs or trace files; use `dumptrc` for traces.

**Required:** A standard DBVM installation.

## Contents

1. [Syntax](#1-syntax)
2. [Command-line options](#2-command-line-options)
3. [Creating a profile](#3-creating-a-profile)
4. [Viewing a profile](#4-viewing-a-profile)
5. [Statement statistics](#5-statement-statistics)
6. [Example](#6-example)

## 1. Syntax

The general form includes a view or statistics mode and a list of files.

```text
altiProfile [-h] [-len length] FILE [FILE ...]
altiProfile -stat query|session [-out text|csv] FILE [FILE ...]
```

Without `-stat`, the utility writes the profile contents as text to standard
output. With `-stat`, it creates statistics files.

## 2. Command-line options

These options set the processing mode, output format and value length.

| Option | Purpose |
|---|---|
| `-h` | Show help. |
| `-stat query` | Build SQL statement statistics. |
| `-stat session` | Build SQL statement statistics grouped by session. |
| `-out text` | Write statistics only to a text file. Valid only with `-stat`. |
| `-out csv` | Write statistics only to a CSV file. Valid only with `-stat`. |
| `-len length` | Limit the length of bind parameter values (`[BIND]`); it does not affect SQL text. `0` means no limit. |

Without `-out`, statistics are written in both text and CSV formats. Neither
`-len` nor `-out` is shown by `-h`; by default the length is unlimited.

## 3. Creating a profile

Profiling is enabled by `QUERY_PROF_FLAG`. `0` disables recording; other values
select the data to record and may be combined:

| Value | Data |
|---|---|
| `1` | `[STATEMENT]`: SQL text, execution time, index and disk access information. |
| `2` | `[BIND]`: bind parameter values. |
| `4` | `[PLAN]`: execution plan. |
| `8` | `[SESSION STAT]`: session state (`V$SESSTAT`) every 3 seconds. |
| `16` | `[SYSTEM STAT]`: system state (`V$SYSSTAT`) every 3 seconds. |
| `32` | `[MEMORY STAT]`: memory state (`V$MEMSTAT`) every 3 seconds. |

The default 3-second interval is set by the `CM_DISCONN_DETECT_TIME` property.

For example, `37` (`1 + 4 + 32`) records statement information, plans, and memory
state. Also enable `TIMED_STATISTICS` for correct execution timings:

```sql
ALTER SYSTEM SET QUERY_PROF_FLAG = 1;
ALTER SYSTEM SET TIMED_STATISTICS = 1;
```

If profiling is already active, set `QUERY_PROF_FLAG = 0` first and then set the
required value: changing an active profile without disabling it first fails with
ERR-0106C.

Profiles are created in `QUERY_PROF_LOG_DIR`, by default `$ALTIBASE_HOME/trc`,
with names `alti-<time>-<number>.prof`. The time is a Unix epoch value in seconds.
When `QUERY_PROF_FILE_SIZE` is reached, the next file is created with an
incremented number. The default file size limit is 100 MB; `0` removes the limit,
and the maximum file size is 4 GB.

Profiles are created with `0600` permissions by the server process. Reading them
requires access as that user or equivalent privileges.

Profiling records data for every SQL statement and, with flags `8`, `16` and
`32`, session, system and memory state every 3 seconds, so files grow quickly.
Enable it for a limited time and monitor free disk space.

## 4. Viewing a profile

The utility writes profile records as text.

```bash
altiProfile $ALTIBASE_HOME/trc/alti-1286503704-0.prof
```

The output contains `STATEMENT`, `BIND`, `PLAN`, `SESSION STAT`, `SYSTEM STAT`
and `MEMORY STAT` records in the order in which they were written. Redirect the
output to save it:

```bash
altiProfile $ALTIBASE_HOME/trc/alti-1286503704-0.prof > profile.txt
```

Multiple files may be specified; they are processed in order.

## 5. Statement statistics

The utility aggregates statement executions and builds a report.

```bash
altiProfile -stat query $ALTIBASE_HOME/trc/*.prof
```

The utility reads all specified profiles and aggregates `STATEMENT` records by
SQL text. Results are sorted by `TOTAL` descending, then by `COUNT` descending.

| Column | Meaning |
|---|---|
| `COUNT` | Number of executions. |
| `AVG` | Average time of successful executions, in seconds (`TOTAL / SUCCESS`). `Avg(Time)` in `[TOTAL]`/`[SUB-TOTAL]` is computed over all executions. |
| `TOTAL` | Total execution time, in seconds. |
| `MIN` | Minimum execution time, in seconds. |
| `MAX` | Maximum execution time, in seconds. |
| `SUCCESS` | Executions with a non-zero `EXECUTE Result` (including rebuild, retry, queue empty); the first execution of each query is always counted here. In the CSV header the column is named `SUCCES`. |
| `FAIL` | Executions with `EXECUTE Result = 0`. |
| `QUERY` | SQL statement text. |

With `-stat session`, a `SESSION` identifier is added at the beginning of each
row. A `[SUB-TOTAL]` is printed for each session; there is no overall total in
this mode. In `-stat query` mode, a `[TOTAL] Count(Query): N Avg(Time): ...
Sum(Time): ...` line is printed after the rows.

Statistics are written to the current directory as
`alti-prof-stat-<time>.txt` and `alti-prof-stat-<time>.csv`. In the CSV file,
values are comma-separated and the SQL text is quoted.

Select one format:

```bash
altiProfile -stat query -out csv $ALTIBASE_HOME/trc/*.prof
altiProfile -stat session -out text $ALTIBASE_HOME/trc/*.prof
```

## 6. Example

The example shows enabling profiling, collecting statistics and viewing a profile.

```bash
# Enable profile recording
isql -s localhost -u sys -p manager
```

```sql
ALTER SYSTEM SET QUERY_PROF_FLAG = 1;
ALTER SYSTEM SET TIMED_STATISTICS = 1;
-- run the statements under investigation
ALTER SYSTEM SET QUERY_PROF_FLAG = 0;
EXIT;
```

```bash
# Build statistics from all profiles
cd /tmp
altiProfile -stat query $ALTIBASE_HOME/trc/*.prof

# Limit the length of bind parameter values when viewing a profile
altiProfile -len 160 $ALTIBASE_HOME/trc/alti-1286503704-0.prof
```

[Back to section](README.md) · [Home](../../README.md)
