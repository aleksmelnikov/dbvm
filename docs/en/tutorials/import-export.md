[Back to section](README.md) · [Home](../README.md)

# Import and export

A logical backup of a table: exporting its structure and data to files with
`iloader`, changing the table and restoring its contents from the file. The
example runs in the container from the [quick start](quick-start.md).

## Contents

1. [Starting the container](#1-starting-the-container)
2. [Table for the example](#2-table-for-the-example)
3. [FORM file](#3-form-file)
4. [Exporting data](#4-exporting-data)
5. [Changing the data](#5-changing-the-data)
6. [Loading data from the file](#6-loading-data-from-the-file)
7. [Checking the result](#7-checking-the-result)
8. [Finishing](#8-finishing)

## 1. Starting the container

We need an OS shell inside the container, so we use `shell` mode:

```bash
docker run --name dbvm-iloader -it --rm -e MODE=shell -u altibase registry.dbvm.com/dbvm-astralinux-2.12.46
```

The flags of the command:

- `run` — create and start the container;
- `--name dbvm-iloader` — container name;
- `-it` — interactive mode with a terminal;
- `--rm` — remove the container on exit;
- `-e MODE=shell` — open an OS shell after the database starts;
- `-u altibase` — user inside the container;
- the last argument is the image name.

> **Warning:** the `--rm` flag removes the container on exit, along with the
> data created inside it. This is acceptable for a demo; to keep the data, run
> the container without `--rm`.

## 2. Table for the example

Connect to the database and create a table with two rows:

```bash
isql -s localhost -u sys -p manager
```

Flags of the command:

- `-s localhost` — server name or IP address; `localhost` is the server inside the container;
- `-u sys` — database user name;
- `-p manager` — user password.

```sql
CREATE TABLE export_demo (id INTEGER, name VARCHAR(20));
INSERT INTO export_demo VALUES (1, 'alpha');
INSERT INTO export_demo VALUES (2, 'beta');
COMMIT;
SELECT * FROM export_demo;
exit;
```

```text
Create success.
1 row inserted.
1 row inserted.
Commit success.
ID          NAME
---------------
1           alpha
2           beta
2 rows selected.
```

## 3. FORM file

`iloader` exports data in a format described by a FORM file. Create it with
`formout` and inspect it:

```bash
cd ~
iloader -s localhost -u sys -p manager formout -T export_demo -f export_demo.fmt
```

Flags of the command:

- `-s localhost` — server;
- `-u sys` — database user;
- `-p manager` — user password;
- `formout` — create a FORM file;
- `-T export_demo` — table;
- `-f export_demo.fmt` — FORM file name.

```bash
cat export_demo.fmt
```

```text
table EXPORT_DEMO
{
"ID" integer;
"NAME" varchar (20);
}
DATA_NLS_USE=UTF8
```

The value depends on the connection character set (`NLS_USE`).

## 4. Exporting data

`out` writes the rows of the table to a data file:

```bash
iloader -s localhost -u sys -p manager out -f export_demo.fmt -d export_demo.dat
```

Flags of the command:

- `-s localhost` — server;
- `-u sys` — database user;
- `-p manager` — user password;
- `out` — export data;
- `-f export_demo.fmt` — FORM file;
- `-d export_demo.dat` — data file.

```text
     DOWNLOAD : 5.3050 msec

     Total 2 record download(EXPORT_DEMO)
```

```bash
cat export_demo.dat
```

```text
1,"alpha"
2,"beta"
```

## 5. Changing the data

Delete one row so that the table can be restored from the file later:

```bash
isql -s localhost -u sys -p manager
```

Flags of the command:

- `-s localhost` — server;
- `-u sys` — database user;
- `-p manager` — user password.

```sql
DELETE FROM export_demo WHERE id=2;
SELECT * FROM export_demo;
exit;
```

```text
1 row deleted.
ID          NAME
---------------
1           alpha
1 row selected.
```

## 6. Loading data from the file

`in` with `replace` mode replaces the contents of the table with the data from
the file. The `-log` and `-bad` files receive the load log and the rows with
errors:

```bash
iloader -s localhost -u sys -p manager in -f export_demo.fmt -d export_demo.dat \
  -mode replace -log export_demo.log -bad export_demo.bad
```

Flags of the command:

- `-s localhost` — server;
- `-u sys` — database user;
- `-p manager` — user password;
- `in` — load data;
- `-f export_demo.fmt` — FORM file;
- `-d export_demo.dat` — data file;
- `-mode replace` — replace the table contents;
- `-log export_demo.log` — load log;
- `-bad export_demo.bad` — rows with errors.

```text
     UPLOAD : 19.1840 msec

     Load Count  : 2(EXPORT_DEMO)
```

## 7. Checking the result

Connect again and verify that both rows are restored:

```bash
isql -s localhost -u sys -p manager
```

Flags of the command:

- `-s localhost` — server;
- `-u sys` — database user;
- `-p manager` — user password.

```sql
SELECT * FROM export_demo;
exit;
```

```text
ID          NAME
---------------
1           alpha
2           beta
2 rows selected.
```

Inspect the load log:

```bash
cat export_demo.log
cat export_demo.bad
```

```text
<DataLoad>
TableName : EXPORT_DEMO
Start Time : Mon Nov 23 13:34:42 2026
End Time : Mon Nov 23 13:34:42 2026
Total Row Count : 2
Load Row Count  : 2
Error Row Count : 0
```

`export_demo.bad` is empty — no errors occurred during the load.

## 8. Finishing

Exit the container shell:

```bash
exit
```

Next: [shutting down the container](quick-start.md#5-finishing-work-with-the-container).

[Back to section](README.md) · [Home](../README.md)
