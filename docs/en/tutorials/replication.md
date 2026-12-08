[Back to section](README.md) · [Home](../README.md)

# Replication of two databases

Set up `Active — Standby` replication between two DBVM databases: create
identical tables, a replication object, start it and check that a new row
appears in the second database.

## Contents

1. [Starting the containers](#1-starting-the-containers)
2. [Container IP addresses](#2-container-ip-addresses)
3. [Checking the replication port](#3-checking-the-replication-port)
4. [Schemas and tables](#4-schemas-and-tables)
5. [Creating the replication](#5-creating-the-replication)
6. [Starting replication](#6-starting-replication)
7. [Checking replication](#7-checking-replication)
8. [Stopping and dropping](#8-stopping-and-dropping)
9. [Finishing](#9-finishing)

## 1. Starting the containers

Start two containers with the replication port enabled:

```bash
docker run -d --name dbvm-rep-pr -u altibase -e MODE=daemon -e MASTER_REP_PORT=35001 registry.dbvm.com/dbvm-astralinux-2.12.46
docker run -d --name dbvm-rep-by -u altibase -e MODE=daemon -e MASTER_REP_PORT=35001 registry.dbvm.com/dbvm-astralinux-2.12.46
```

Flags of the command:

- `-d` — run in the background;
- `--name dbvm-rep-pr` — name of the first container (the second is `dbvm-rep-by`);
- `-u altibase` — user inside the container;
- `-e MODE=daemon` — create and start the database, then wait;
- `-e MASTER_REP_PORT=35001` — replication port;
- `registry.dbvm.com/dbvm-astralinux-2.12.46` — image name.

Wait until both databases are ready:

```bash
docker logs dbvm-rep-pr | grep 'STARTUP Process SUCCESS'
docker logs dbvm-rep-by | grep 'STARTUP Process SUCCESS'
```

```text
--- STARTUP Process SUCCESS ---
--- STARTUP Process SUCCESS ---
```

## 2. Container IP addresses

Save the IP addresses in variables:

```bash
IP_PR=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' dbvm-rep-pr)
IP_BY=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' dbvm-rep-by)
echo "$IP_PR $IP_BY"
```

```text
172.17.0.3 172.17.0.4
```

Flags of the command:

- `-f` — `docker inspect` output template;
- `dbvm-rep-pr`, `dbvm-rep-by` — container names.

These are the addresses of this run; the next run may produce different values.

## 3. Checking the replication port

Check the port in both databases:

**dbvm-rep-pr**

```bash
docker exec -i dbvm-rep-pr bash -lc 'source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba -noprompt' <<EOF
set vertical on;
SELECT NAME, VALUE1 FROM V$PROPERTY WHERE NAME = 'REPLICATION_PORT_NO';
exit;
EOF
```

Flags of the command:

- `-i` — pass commands through standard input;
- `dbvm-rep-pr`, `dbvm-rep-by` — container names;
- `isql`: `-u sys` — user, `-p manager` — password, `-sysdba` — SYSDBA mode.

```text
NAME   : REPLICATION_PORT_NO
VALUE1 : 35001

1 row selected.
```

**dbvm-rep-by**

```bash
docker exec -i dbvm-rep-by bash -lc 'source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba -noprompt' <<EOF
set vertical on;
SELECT NAME, VALUE1 FROM V$PROPERTY WHERE NAME = 'REPLICATION_PORT_NO';
exit;
EOF
```

```text
NAME   : REPLICATION_PORT_NO
VALUE1 : 35001

1 row selected.
```

## 4. Schemas and tables

DDL is not replicated, so create the user `hh` and the `employees` table in
both databases. A replicated table must have a primary key.

**dbvm-rep-pr**

```bash
docker exec -i dbvm-rep-pr bash -lc 'source /home/altibase/set_altibase.env; isql -s localhost -u sys -p manager' <<EOF
CONNECT sys/manager as sysdba;
CREATE USER hh IDENTIFIED BY hh DEFAULT TABLESPACE SYS_TBS_DISK_DATA;
CONNECT hh/hh;
CREATE TABLE employees (
    id         INTEGER PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name  VARCHAR(50) NOT NULL,
    position   VARCHAR(50),
    salary     NUMERIC(10,2),
    hired_at   DATE
);
INSERT INTO employees VALUES (1, 'John', 'Doe', 'Manager', 50000, TO_DATE('2022-01-15','YYYY-MM-DD'));
INSERT INTO employees VALUES (2, 'Anna', 'Petrovich', 'Developer', 65000, TO_DATE('2022-05-20','YYYY-MM-DD'));
INSERT INTO employees VALUES (3, 'Helen', 'Semenova', 'HR Specialist', 45000, TO_DATE('2022-03-10','YYYY-MM-DD'));
COMMIT;
exit;
EOF
```

Flags of the command:

- `-i` — pass commands through standard input;
- `dbvm-rep-pr`, `dbvm-rep-by` — container names;
- `isql`: `-s localhost` — server, `-u sys` — user, `-p manager` — password.

```text
Connect success.
Connect success.
Create success.
Create success.
1 row inserted.
1 row inserted.
1 row inserted.
Commit success.
```

**dbvm-rep-by**

```bash
docker exec -i dbvm-rep-by bash -lc 'source /home/altibase/set_altibase.env; isql -s localhost -u sys -p manager' <<EOF
CONNECT sys/manager as sysdba;
CREATE USER hh IDENTIFIED BY hh DEFAULT TABLESPACE SYS_TBS_DISK_DATA;
CONNECT hh/hh;
CREATE TABLE employees (
    id         INTEGER PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name  VARCHAR(50) NOT NULL,
    position   VARCHAR(50),
    salary     NUMERIC(10,2),
    hired_at   DATE
);
INSERT INTO employees VALUES (1, 'John', 'Doe', 'Manager', 50000, TO_DATE('2022-01-15','YYYY-MM-DD'));
INSERT INTO employees VALUES (2, 'Anna', 'Petrovich', 'Developer', 65000, TO_DATE('2022-05-20','YYYY-MM-DD'));
INSERT INTO employees VALUES (3, 'Helen', 'Semenova', 'HR Specialist', 45000, TO_DATE('2022-03-10','YYYY-MM-DD'));
COMMIT;
exit;
EOF
```

```text
Connect success.
Connect success.
Create success.
Create success.
1 row inserted.
1 row inserted.
1 row inserted.
Commit success.
```

## 5. Creating the replication

Create a replication object in each database, pointing to the other database
and port `35001`. The command is assembled in the host shell, so the IP is
taken from a variable.

**dbvm-rep-pr**

```bash
docker exec -i dbvm-rep-pr bash -lc "source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba -noprompt" <<EOF
CREATE REPLICATION rep1 WITH '$IP_BY',35001 FROM hh.employees TO hh.employees;
exit;
EOF
```

```text
Create success.
```

**dbvm-rep-by**

```bash
docker exec -i dbvm-rep-by bash -lc "source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba -noprompt" <<EOF
CREATE REPLICATION rep1 WITH '$IP_PR',35001 FROM hh.employees TO hh.employees;
exit;
EOF
```

```text
Create success.
```

## 6. Starting replication

Start replication in `dbvm-rep-pr`:

**dbvm-rep-pr**

```bash
docker exec -i dbvm-rep-pr bash -lc 'source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba -noprompt' <<EOF
alter replication rep1 start;
exit;
EOF
```

```text
Alter success.
```

Check the sender and the receiver.

**dbvm-rep-pr (sender)**

```bash
docker exec -i dbvm-rep-pr bash -lc 'source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba -noprompt' <<EOF
select REP_NAME, START_FLAG, NET_ERROR_FLAG, SENDER_IP, PEER_IP, PEER_PORT,
       REPL_MODE, ACT_REPL_MODE from v$repsender;
exit;
EOF
```

```text
REP_NAME       : REP1
START_FLAG     : 0
NET_ERROR_FLAG : 0
SENDER_IP      : 172.17.0.3
PEER_IP        : 172.17.0.4
PEER_PORT      : 35001
REPL_MODE      : LAZY
ACT_REPL_MODE  : LAZY

1 row selected.
```

**dbvm-rep-by (receiver)**

```bash
docker exec -i dbvm-rep-by bash -lc 'source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba -noprompt' <<EOF
select REP_NAME, MY_IP, MY_PORT, PEER_IP, INSERT_SUCCESS_COUNT
from v$repreceiver;
exit;
EOF
```

```text
REP_NAME             : REP1
MY_IP                : 172.17.0.4
MY_PORT              : 35001
PEER_IP              : 172.17.0.3
INSERT_SUCCESS_COUNT : 0

1 row selected.
```

## 7. Checking replication

Add a row in `dbvm-rep-pr`:

**dbvm-rep-pr**

```bash
docker exec -i dbvm-rep-pr bash -lc 'source /home/altibase/set_altibase.env; isql -s localhost -u hh -p hh' <<EOF
INSERT INTO employees VALUES (4, 'Tom', 'Jones', 'Developer', 52000, TO_DATE('2023-01-15','YYYY-MM-DD'));
COMMIT;
exit;
EOF
```

```text
1 row inserted.
Commit success.
```

Check it in `dbvm-rep-by`:

**dbvm-rep-by**

```bash
docker exec -i dbvm-rep-by bash -lc 'source /home/altibase/set_altibase.env; isql -s localhost -u hh -p hh' <<EOF
set vertical on;
SELECT id, first_name, last_name, salary FROM employees WHERE id=4;
exit;
EOF
```

```text
ID         : 4
FIRST_NAME : Tom
LAST_NAME  : Jones
SALARY     : 52000

1 row selected.
```

The receiver's insert counter has increased:

**dbvm-rep-by**

```bash
docker exec -i dbvm-rep-by bash -lc 'source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba -noprompt' <<EOF
select INSERT_SUCCESS_COUNT from v$repreceiver;
exit;
EOF
```

```text
INSERT_SUCCESS_COUNT
--------------------
1

1 row selected.
```

## 8. Stopping and dropping

Stop replication in `dbvm-rep-pr` and drop the object in both databases.

**dbvm-rep-pr**

```bash
docker exec -i dbvm-rep-pr bash -lc 'source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba -noprompt' <<EOF
alter replication rep1 stop;
drop replication rep1;
exit;
EOF
```

```text
Alter success.
Drop success.
```

**dbvm-rep-by**

```bash
docker exec -i dbvm-rep-by bash -lc 'source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba -noprompt' <<EOF
drop replication rep1;
exit;
EOF
```

```text
Drop success.
```

## 9. Finishing

> **Warning:** `docker rm` removes the containers and all data inside them.

End the sessions and remove the containers:

```bash
docker stop dbvm-rep-pr dbvm-rep-by
docker rm dbvm-rep-pr dbvm-rep-by
```

[Back to section](README.md) · [Home](../README.md)
