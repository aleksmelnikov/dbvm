[Back to section](../README.md) · [Home](../../README.md)

# dumptrc

Converts trace logs from `$ALTIBASE_HOME/trc` into a readable form. It is most
often used after an abnormal server shutdown.

**Required:** Access to `$ALTIBASE_HOME/trc`.

## Contents

1. [Syntax](#1-syntax)
2. [Options](#2-options)
3. [Example](#3-example)

## 1. Syntax

```text
dumptrc [options]
```

## 2. Options

| Option | Purpose |
|---|---|
| `-a` | Print all logs. |
| `-i` | Print only the specified log; can be repeated. |
| `-e` | Exclude the specified log; can be repeated. Incompatible with `-i`; without `-a` it applies to the whole set of logs. |
| `-c` | Print the call stack and the log before it; addresses are resolved to function names (except with `-s`). Requires the `ERROR` log to be included; without `-a`/`-e`/`-i` it prints the stack only. |
| `-s` | Print stack addresses only; used with `-c`. |
| `-t` | Records of the given time in `YYYYMMDDHHmmSS` format. |
| `-f` | Follow the logs and print new records without reopening the file (like `tail -f`, not `tail -F`). |
| `-n` | Lines per log, from `1` to `127`; the default is `10`, but `1` with `-c` or `-t` unless `-n` is given explicitly. |
| `-H` | Time zone difference from `-24` to `24`. |
| `-p` | Log directory; defaults to `$ALTIBASE_HOME/trc`. |
| `-h` | Show help. |
| `-x` | Continue even if the version does not match. |
| `-v` | Show the version. |
| `-m` | Print the address-to-function map (not shown by `-h`). |

For `-i` and `-e`, specify a log key rather than a file name: `ERROR`, `SERVER`,
`SM`, `RP`, `QP`, `JOB`, `SD`, `DK`, `XA`, `MM`, `RP_CONFLICT`, `DUMP`,
`SNMP`, `CM`, `MISC`, `LB`. (The `FIT` key is accepted only in builds with
`ALTIBASE_FIT_CHECK`.)

In the tested build, without `-x` the utility prints `Altibase version doesn't
match this dumptrc` and exits. The check runs before `-h` and `-v` are handled,
so these also require `-x` (`dumptrc -x -h`, `dumptrc -x -v`); `-?` is not a help
key.

## 3. Example

```bash
dumptrc -x -p $ALTIBASE_HOME/trc -i ERROR -n 5
```

```text
Path : $ALTIBASE_HOME/trc
[2026/10/26 17:10:20 6FC] Dump of Stack
SIGNAL INFORMATION ==============================
Signal 11(SIGSEGV) caught.
...
```

Records of the `SERVER` log for the given time:

```bash
dumptrc -x -p $ALTIBASE_HOME/trc -i SERVER -t 20261122211826 -n 2
```

```text
Path : $ALTIBASE_HOME/trc
[2026/11/22 21:18:25 34F][PID:763799][Thread-140626299467456][LWP-763802]
  [SM] Rebuilding Indices [Total Count:161]
```

Excluding a log while printing all others:

```bash
dumptrc -x -a -e SERVER -n 1
```

The output depends on the log contents.

[Back to section](../README.md) · [Home](../../README.md)
