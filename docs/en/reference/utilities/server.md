[Back to section](../README.md) · [Home](../../README.md)

# server

A server management script: creating a database, starting, stopping and listing tables.

**Required:** A shell and the scripts in `$ALTIBASE_HOME/bin`.

## Contents

1. [Syntax](#1-syntax)
2. [Commands](#2-commands)
3. [Example](#3-example)
4. [Unresolved issues](#4-unresolved-issues)

## 1. Syntax

```text
server { start | stop | kill | status | create db_charset national_charset | restart | downgrade }
```

## 2. Commands

| Command | Purpose |
|---|---|
| `start` | Start the server. |
| `stop` | Stop the server. |
| `restart` | Restart the server. |
| `status` | List the `TAB` tables (`select * from tab;`) rather than the server status. |
| `create` | Create the `mydb` database with the given character sets; the server must be stopped; exactly two arguments are required, otherwise `Usage: server create [DB Character-set] [National Character-set]`. |
| `kill` | Terminate the server forcibly. |
| `downgrade` | Downgrade the database metadata version; the database must be stopped. |

A return code of `0` means the command was recognized (including when `create`
or `downgrade` was refused because the server is running); `1` means an unknown
command or an invalid argument count for `create`.

## 3. Example

```bash
server status
```

The `TAB` listing is printed instead of the status.

## 4. Unresolved issues

- `server status` runs `SELECT * FROM TAB` instead of showing the server status.

[Back to section](../README.md) · [Home](../../README.md)
