[Back to section](../README.md) · [Home](../../README.md)

# checkServer

Watches the server process and runs a given script on abnormal termination —
for example, a restart script. With `server stop`, the script is not executed:
`server` calls `killCheckServer` first.

**Required:** A shell and permission to manage the server process.

## Contents

1. [Syntax](#1-syntax)
2. [Options](#2-options)
3. [Example](#3-example)

## 1. Syntax

```text
checkServer [-n] [-f server-restart-script-file]
```

At least one option is required; with no parameters the utility prints
`USAGE : checkServer [-n] {-f server_restart_script_file}` and returns 255.

## 2. Options

| Option | Purpose |
|---|---|
| `-n` | Run in the current terminal; without it the utility goes to the background. |
| `-f` | Restart script run after an abnormal server termination. It is started through `sh`. With `server stop`, the `server` script calls `killCheckServer` first, so the restart script is not executed. |

## 3. Example

Run the utility in the current terminal:

```bash
checkServer -n -f ./restart.sh
```

```text
Initializing File Lock..
Check Lock File Existence..
[SUCCESS] ok. Lock File Existence..
Open File Lock..
[SUCCESS] ok. File Lock Opened..
pidFilename : $ALTIBASE_HOME/trc/checkServer.pid
[SUCCESS] ok. Waiting Altibase-Process To Lock..
```

Without `-n` the utility goes to the background. After the server terminates it
runs the script, waits 5 seconds and starts watching the process again.

The PID is stored in `$ALTIBASE_HOME/trc/checkServer.pid`, the log in
`$ALTIBASE_HOME/trc/checkServer.log`. If a PID file is left after an abnormal
termination, startup fails with `ERROR CODE : -19`; the file must be removed.

Use `killCheckServer` to stop the utility — it prints `checkServer killed.` and
removes the PID file.

[Back to section](../README.md) · [Home](../../README.md)
