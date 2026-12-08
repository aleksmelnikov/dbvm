[Back to section](../README.md) · [Home](../../README.md)

# killCheckServer

Terminates a running `checkServer` utility.

**Required:** A running `checkServer` utility.

## Contents

1. [Syntax](#1-syntax)
2. [Example](#2-example)

## 1. Syntax

```text
killCheckServer
```

The utility takes no options.

## 2. Example

```bash
killCheckServer
```

```text
checkServer killed.
```

After a successful termination the file
`$ALTIBASE_HOME/trc/checkServer.pid` is removed and the exit code is `0`.

If `checkServer` is not running and there is no PID file, the utility prints
`ERROR CODE : -27` and returns exit code `255`.

[Back to section](../README.md) · [Home](../../README.md)
