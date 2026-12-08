[Back to section](README.md) · [Home](../README.md)

# Transactions and visibility

How changes made in one session become visible to another: two isql sessions,
a change without a commit, `COMMIT` and `ROLLBACK`. The example runs with the
container from the [quick start](quick-start.md).

## Contents

1. [Starting the container](#1-starting-the-container)
2. [Table and initial row](#2-table-and-initial-row)
3. [Two sessions](#3-two-sessions)
4. [Change without commit](#4-change-without-commit)
5. [Committing the change](#5-committing-the-change)
6. [Rolling back the change](#6-rolling-back-the-change)
7. [Finishing](#7-finishing)

## 1. Starting the container

The container must run in the background — two sessions will connect to it:

```bash
docker run -d --name dbvm-tx -u altibase -e MODE=daemon registry.dbvm.com/dbvm-astralinux-2.12.46
```

Flags of the command:

- `-d` — run in the background;
- `--name dbvm-tx` — container name;
- `-u altibase` — user inside the container;
- `-e MODE=daemon` — create and start the database, then wait;
- `registry.dbvm.com/dbvm-astralinux-2.12.46` — image name.

Wait until the database is ready:

```bash
docker logs dbvm-tx | grep 'STARTUP Process SUCCESS'
```

```text
--- STARTUP Process SUCCESS ---
```

## 2. Table and initial row

Connect to the database and create a table with one row:

```bash
docker exec -it dbvm-tx bash -lc 'source /home/altibase/set_altibase.env; isql -s localhost -u sys -p manager'
```

Flags of the command:

- `-it` — interactive mode with a terminal;
- `dbvm-tx` — container name;
- `bash -lc` — start a shell with the environment loaded;
- `isql` — connection options: `-s localhost`, `-u sys`, `-p manager`.

```sql
CREATE TABLE tx_demo (id INTEGER, name VARCHAR(20));
INSERT INTO tx_demo VALUES (1, 'alpha');
COMMIT;
exit;
```

```text
Create success.
1 row inserted.
Commit success.
```

## 3. Two sessions

Open two terminals and connect to the database in each — these are sessions A
and B. Use the same connection command as in section 2.

Each command is preceded by the session it runs in: **Session A** or
**Session B**.

## 4. Change without commit

In session A, change the row but do not commit it:

**Session A**

```sql
UPDATE tx_demo SET name='changed' WHERE id=1;
```

```text
1 row updated.
```

In session B, the query still shows the old value:

**Session B**

```sql
SELECT * FROM tx_demo;
```

```text
ID          NAME
-------------------------------------
1           alpha
1 row selected.
```

## 5. Committing the change

Commit the change in session A:

**Session A**

```sql
COMMIT;
```

```text
Commit success.
```

Now session B sees the new value:

**Session B**

```sql
SELECT * FROM tx_demo;
```

```text
ID          NAME
-------------------------------------
1           changed
1 row selected.
```

## 6. Rolling back the change

Change the row again in session A, but roll it back this time:

**Session A**

```sql
UPDATE tx_demo SET name='second' WHERE id=1;
ROLLBACK;
```

```text
1 row updated.
Rollback success.
```

Session B still sees `(1, changed)` — the rollback returned the last
committed value:

**Session B**

```sql
SELECT * FROM tx_demo;
```

```text
ID          NAME
-------------------------------------
1           changed
1 row selected.
```

## 7. Finishing

End both sessions:

```sql
exit;
```

> **Warning:** `docker rm` removes the container and all data inside it.

Stop and remove the container:

```bash
docker stop dbvm-tx
docker rm dbvm-tx
```

[Back to section](README.md) · [Home](../README.md)
