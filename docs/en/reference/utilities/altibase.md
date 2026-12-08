[Back to section](../README.md) · [Home](../../README.md)

# altibase

The server executable of DBVM. In everyday operation the server is started and
stopped with [isql](isql.md) in SYSDBA mode or with the [server](server.md)
utility; `altibase` is mainly used to print the version of the installed build.

**Required:** A standard DBVM installation.

## Contents

1. [Syntax](#1-syntax)
2. [Options](#2-options)
3. [Printing the version](#3-printing-the-version)
4. [Foreground mode](#4-foreground-mode)

## 1. Syntax

```text
altibase {-v | -n}
```

## 2. Options

| Option | Purpose |
|---|---|
| `-v` | Print the version of the installed DBMS and build details. |
| `-n` | Run the server in the current terminal instead of the background. |

Calling the utility without arguments does not start the server; it prints a
reminder to use isql in SYSDBA mode:

```text
Please use isql -sysdba
```

## 3. Printing the version

```bash
altibase -v
```

The output contains the product version, build platform and date, and the
versions of the database core, metadata and protocols. The platform, compiler
and date depend on the build.

## 4. Foreground mode

The `-n` option starts the server in the current terminal in the SERVICE phase.
To start and stop the server normally, use `isql -sysdba` (`startup`,
`shutdown`) or the `server` utility.

[Back to section](../README.md) · [Home](../../README.md)
