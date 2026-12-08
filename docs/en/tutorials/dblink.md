[Back to section](README.md) · [Home](../README.md)

# Dblink

Linking two DBVM databases with a database link and checking a query against the
remote database through it.

## Contents

1. [Starting the containers](#1-starting-the-containers)
2. [Container IP addresses](#2-container-ip-addresses)
3. [Configuring dblink.conf](#3-configuring-dblinkconf)
4. [Restarting the linker](#4-restarting-the-linker)
5. [Creating the dblink](#5-creating-the-dblink)
6. [Querying through the dblink](#6-querying-through-the-dblink)
7. [Dropping the dblink](#7-dropping-the-dblink)
8. [Finishing](#8-finishing)

## 1. Starting the containers

Start two containers with databases — `dbvm-pr` and `dbvm-by`:

```bash
docker run -d --name dbvm-pr -u altibase -e MODE=daemon registry.dbvm.com/dbvm-astralinux-2.12.46
docker run -d --name dbvm-by -u altibase -e MODE=daemon registry.dbvm.com/dbvm-astralinux-2.12.46
```

Flags of the command:

- `-d` — run in the background;
- `--name dbvm-pr` — name of the first container (the second one is `dbvm-by`);
- `-u altibase` — user inside the container;
- `-e MODE=daemon` — create and start the database, then wait;
- `registry.dbvm.com/dbvm-astralinux-2.12.46` — image name.

Wait until both databases are ready:

```bash
docker logs dbvm-pr | grep 'STARTUP Process SUCCESS'
docker logs dbvm-by | grep 'STARTUP Process SUCCESS'
```

```text
--- STARTUP Process SUCCESS ---
--- STARTUP Process SUCCESS ---
```

## 2. Container IP addresses

Save the IP addresses of both containers in variables:

```bash
IP_PR=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' dbvm-pr)
IP_BY=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' dbvm-by)
echo "$IP_PR $IP_BY"
```

Flags of the command:

- `-f` — `docker inspect` output template;
- `dbvm-pr`, `dbvm-by` — container names.

```text
172.17.0.3 172.17.0.4
```

These are the addresses of this run; the next run may produce different values.

## 3. Configuring dblink.conf

In each container, specify the address of the other database for the `target1`
resource. The template contains `127.0.0.1:4111`; replace it with the other
container's IP and port `20300`:

```bash
docker exec dbvm-pr bash -lc "source /home/altibase/set_altibase.env; sed -i -e 's/127.0.0.1:4111/$IP_BY:20300/g' \$ALTIBASE_HOME/conf/dblink.conf"
docker exec dbvm-by bash -lc "source /home/altibase/set_altibase.env; sed -i -e 's/127.0.0.1:4111/$IP_PR:20300/g' \$ALTIBASE_HOME/conf/dblink.conf"
```

Flags of the command:

- `dbvm-pr`, `dbvm-by` — container names;
- `$IP_BY`, `$IP_PR` — container IP addresses;
- `bash -lc` — shell with the environment loaded;
- `sed -i` — replace the address in the file in place.

Check the result in both containers:

```bash
docker exec dbvm-pr bash -lc 'source /home/altibase/set_altibase.env; grep -A3 "NAME           = \"target1\"" $ALTIBASE_HOME/conf/dblink.conf'
docker exec dbvm-by bash -lc 'source /home/altibase/set_altibase.env; grep -A3 "NAME           = \"target1\"" $ALTIBASE_HOME/conf/dblink.conf'
```

```text
            NAME           = "target1"
            JDBC_DRIVER    = "/home/altibase/altibase_home/lib/Altibase.jar"
            CONNECTION_URL = "jdbc:Altibase://172.17.0.4:20300/mydb"
            USER           = "sys"

            NAME           = "target1"
            JDBC_DRIVER    = "/home/altibase/altibase_home/lib/Altibase.jar"
            CONNECTION_URL = "jdbc:Altibase://172.17.0.3:20300/mydb"
            USER           = "sys"
```

## 4. Restarting the linker

Open two terminals — one for each database. Connect to each database in
SYSDBA mode and restart the linker process:

```bash
docker exec -it dbvm-pr bash -lc 'source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba'
docker exec -it dbvm-by bash -lc 'source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba'
```

Flags of the command:

- `-it` — interactive mode with a terminal;
- `dbvm-pr`, `dbvm-by` — container names;
- `isql`: `-u sys` — user, `-p manager` — password, `-sysdba` — SYSDBA mode.

In each session:

```sql
alter database linker stop;
alter database linker start;
```

```text
Alter success.
Alter success.
```

## 5. Creating the dblink

Create a private link in both databases — in each container it points to the other one.

**dbvm-pr**

```sql
CONNECT sys/manager as sysdba;
CREATE PRIVATE DATABASE LINK link1 CONNECT TO sys IDENTIFIED BY manager USING target1;
```

```text
Connect success.
Create success.
```

**dbvm-by**

```sql
CONNECT sys/manager as sysdba;
CREATE PRIVATE DATABASE LINK link1 CONNECT TO sys IDENTIFIED BY manager USING target1;
```

```text
Connect success.
Create success.
```

`target1` is the resource name from `dblink.conf` that we configured in section 3.

## 6. Querying through the dblink

Compare the signature of the local database with the one behind the link in both containers.

**dbvm-pr**

```sql
set vertical on;
select 'local', DB_SIGNATURE from v$database;
select 'remote', DB_SIGNATURE from v$database@link1;
```

```text
'LOCAL'      : local
DB_SIGNATURE : 4E76170A06D1-6B048667:0003C2CC-1EE02DF9

1 row selected.

'REMOTE'     : remote
DB_SIGNATURE : F2601B9149D1-6B048667:0003171D-1EE02DF9

1 row selected.
```

**dbvm-by**

```sql
set vertical on;
select 'local', DB_SIGNATURE from v$database;
select 'remote', DB_SIGNATURE from v$database@link1;
```

```text
'LOCAL'      : local
DB_SIGNATURE : F2601B9149D1-6B048667:0003171D-1EE02DF9

1 row selected.

'REMOTE'     : remote
DB_SIGNATURE : 4E76170A06D1-6B048667:0003C2CC-1EE02DF9

1 row selected.
```

The signature behind the link matches the local signature of the other container.
The actual values are different on every run.

## 7. Dropping the dblink

Drop the link in both databases:

**dbvm-pr**

```sql
drop private database link link1;
```

```text
Drop success.
```

**dbvm-by**

```sql
drop private database link link1;
```

```text
Drop success.
```

## 8. Finishing

> **Warning:** `docker rm` removes the containers and all data inside them.

End both sessions and remove the containers:

```sql
exit;
```

```bash
docker stop dbvm-pr dbvm-by
docker rm dbvm-pr dbvm-by
```

[Back to section](README.md) · [Home](../README.md)
