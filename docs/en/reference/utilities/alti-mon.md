[Back to section](../README.md) · [Home](../../README.md)

# altiMon

Watches the server process and the host state, writing the collected metrics to
logs. The `altimon.sh` script starts the Java application `altiMon/altimon.jar`.

**Required:** Java 8 or newer, the `JAVA_HOME` and `ALTIBASE_HOME` variables,
the `ps` utility and the `USER` variable; access to `$ALTIBASE_HOME/altiMon`. For
OS metrics, the native PICL library.

## Contents

1. [Syntax](#1-syntax)
2. [Configuration](#2-configuration)
3. [Example call](#3-example-call)
4. [Logs](#4-logs)
5. [Unresolved issues](#5-unresolved-issues)

## 1. Syntax

```text
altimon.sh {start | stop}
```

`start` starts monitoring in the background, first printing the contents of
`altimon_stderr.log`, then the new `altimon.log` lines; `stop` terminates the process by the PID from `altiMon/altimon.pid`. Both
commands find the process through `ps -ef` filtered by `$USER`: if `ps` is
missing or the variable is empty, `start` does not detect an already running
instance and `stop` does not stop it — in that case terminate the process with
`kill` using the PID from `altimon.pid`.

## 2. Configuration

The main file is `$ALTIBASE_HOME/altiMon/conf/config.xml`. Metrics are defined
in `Metrics.xml` and `GroupMetrics.xml` in the same directory.

| Setting | Purpose |
|---|---|
| `Altimon/@monitorOsMetric` | Collect OS metrics: `true` or `false`. |
| `LogDir` | Log directory; defaults to `logs`. |
| `Interval` | Metric collection period, seconds. |
| `MaintenancePeriod` | Log retention, days. |
| `DBConnectionWatchdogCycle` | Database connection check period, seconds. |
| `DateFormat` | Date format in logs. |
| `Target/@Name` | Name of the monitored database. |
| `HomeDirectory` | Server directory; defaults to `$ALTIBASE_HOME`. |
| `User` | Database user; defaults to `sys`. |
| `Password` | Password; the `Encrypted` attribute is required (`Yes`/`No`); with `No` the utility encrypts the password and rewrites `config.xml`. |
| `Port` | Server port. |
| `DbName` | Database name. |
| `NLS` | Connection character set. |
| `IPv6` | Use IPv6. |
| `ConnectionProperties` | Additional connection properties. |

OS metrics are collected through PICL (Platform Information Collection Library),
a native library that the Java application loads via JNI. Its path is set by the
`PICL_LIB` variable in `altimon.sh`. If the platform is not supported, altiMon
exits with `Failed to load the PICL C library`; in that case set
`monitorOsMetric` to `false`, and only database metrics remain.

`User`, `Password`, `Port` and `DbName` must match the target database.

## 3. Example call

```bash
altimon.sh start
```

```text
INFO | ... | Initializing and testing the SQL metric (SESSION_COUNT)...
INFO | ... | --- STARTUP altimon SUCCESS ---
```

```bash
altimon.sh stop
```

```text
Shutting down...
INFO | ... | --- SHUTDOWN altimon SUCCESS ---
```

## 4. Logs

`$ALTIBASE_HOME/altiMon/logs` contains:

- `altimon.log` — operation log;
- `<METRIC>.log` — values (`SESSION_COUNT.log`, `MEMSTAT_SUM.log`, etc.);
- `OsMetrics.log` — all OS metrics;
- `alert.log` — WARNING/CRITICAL alerts;
- `<group name>.csv` — group metrics (`group1.csv`, `group2.csv`);
- `report.html` — configuration report generated at startup.

The `altimon_stderr.log` file is located in `$ALTIBASE_HOME/altiMon`.

## 5. Unresolved issues

- PICL does not support modern kernels: the loader recognizes only Linux with
  kernel 2.x or 3.x. On kernel 6.17 OS metrics are not collected, and with
  `monitorOsMetric="true"` altiMon exits with `Failed to load the PICL C
  library`. Even with `monitorOsMetric="false"`, group metrics that reference OS
  metrics write PICL exceptions to `altimon_stderr.log`; this does not affect
  database metrics.

[Back to section](../README.md) · [Home](../../README.md)
