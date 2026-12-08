[Back to section](../README.md) · [Home](../../README.md)

# altipasswd

Keeps the password in `$ALTIBASE_HOME/conf/syspassword` in sync with a new SYS
password.

**Required:** `ALTIBASE_HOME`, a readable `$ALTIBASE_HOME/conf/altibase.properties`,
read and write access to `$ALTIBASE_HOME/conf/syspassword`, and an interactive
terminal: the utility prompts for passwords through `getpass`. Use `expect` or a
similar tool for automation.

## Contents

1. [Syntax](#1-syntax)
2. [Purpose](#2-purpose)
3. [Example](#3-example)

## 1. Syntax

```text
altipasswd
```

## 2. Purpose

When the database is not in SERVICE state, administrative commands run in isql
with `-sysdba`, and the SYS password is read from the `syspassword` file. After
`ALTER USER` changes the password, the file must be updated. Otherwise startup
and administrative connections outside SERVICE are checked against `syspassword`
and fail; shutdown from SERVICE uses the database password. The password must
also be replaced in the `$ALTIBASE_HOME/bin/server`, `is` and `il` scripts.

## 3. Example

Change the SYS password in the database:

```sql
ALTER USER SYS IDENTIFIED BY manager1234;
```

```text
Alter success.
```

Then update the password file. The utility reads from a terminal, so the example
uses `expect`:

```bash
expect -f /dev/stdin <<EOF
set timeout 10
spawn altipasswd
expect "Previous Password"
send -- "manager\r"
expect "New Password"
send -- "manager1234\r"
expect "Retype New Password"
send -- "manager1234\r"
expect eof
EOF
```

```text
spawn altipasswd
Previous Password :
New Password :
Retype New Password :
```

Check: the new password works, the old one does not.

```bash
isql -s localhost -u sys -p manager1234 -sysdba
```

```text
ISQL_CONNECTION = UNIX, SERVER = localhost
```

```bash
isql -s localhost -u sys -p manager -sysdba
```

```text
[ERR-4102E : Invalid password]
```

[Back to section](../README.md) · [Home](../../README.md)
