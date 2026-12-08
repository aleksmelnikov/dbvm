[Back to section](../README.md) · [Home](../../README.md)

# altiAudit

Converts a binary audit log into a text form.

**Required:** Access to `$ALTIBASE_HOME/trc` with audit logs.

## Contents

1. [Syntax](#1-syntax)
2. [Options](#2-options)
3. [Example](#3-example)

## 1. Syntax

```text
altiAudit [-s] <audit_log_file>
```

```bash
altiAudit -h
```

```text
Usage: altiAudit [-s] INPUT_FILENAME
INPUT_FILENAME : The name of the file to print information.
-s : Print summarized information.
```

## 2. Options

| Option | Purpose |
|---|---|
| `-s` | Short output: one line per audit record. |
| `<audit_log_file>` | Audit log file. |

## 3. Example

An audit log appears when auditing is enabled and started. Audit conditions are
set by the `AUDIT` statement and started by `ALTER SYSTEM START AUDIT`:

```sql
AUDIT ALL ON app.t1 BY ACCESS WHENEVER SUCCESSFUL;
ALTER SYSTEM START AUDIT;
```

Audit files are stored in the `AUDIT_LOG_DIR` directory (by default
`$ALTIBASE_HOME/trc`) and are named `alti-<time>-<number>.aud`. Records are
buffered and written to the file when the buffer fills or when auditing is
stopped. The current file name is shown by `ls $ALTIBASE_HOME/trc/*.aud`.

Full output with each record split into Session Info, Query Info, Query Elapsed
Time and SQL blocks:

```bash
altiAudit $ALTIBASE_HOME/trc/alti-1795615324-0.aud
```

Short output — the same fields as one line per record:

```bash
altiAudit -s $ALTIBASE_HOME/trc/alti-1795615324-0.aud
```

[Back to section](../README.md) · [Home](../../README.md)
