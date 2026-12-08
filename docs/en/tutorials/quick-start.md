[Back to section](README.md) · [Home](../README.md)

# Quick start

This lesson starts DBVM in a ready-made Docker/Podman image: create a container,
open isql or a shell, run queries and finish. The examples use Docker commands.

The commands in this lesson are run in two environments — the OS shell and the
DBMS client prompt `iSQL>`.

**Commands run in the OS shell:**

The `docker stop` and `docker rm` commands are only needed for a container
started without `--rm`; `docker rmi` removes the image and does not depend on
how the container was started.

- `docker pull registry.dbvm.com/dbvm-astralinux-2.12.46`
- `docker image ls | grep dbvm`
- `docker run --name dbvm-astralinux -it --rm -e MODE=isql -u altibase registry.dbvm.com/dbvm-astralinux-2.12.46`
- `docker run --name dbvm-astralinux -it --rm -e MODE=shell -u altibase registry.dbvm.com/dbvm-astralinux-2.12.46`
- `isql -sysdba -u sys -p manager` — in `shell` mode only
- `echo "$ALTIBASE_HOME"`
- `ls -l "$ALTIBASE_HOME/dbs/system001.dbf"`
- `ps -ef | grep '[a]ltibase'`
- `docker stop dbvm-astralinux`;
- `docker rm dbvm-astralinux`;
- `docker rmi registry.dbvm.com/dbvm-astralinux-2.12.46`;
- `exit`.

**Commands run at the `iSQL>` prompt:**

- `!ls -l $ALTIBASE_HOME/dbs/system001.dbf`
- `!hostname`
- `select * from tab;`
- `select * from v$tab;`
- `set vertical on;`
- `select * from v$version;`
- `exit;`

## Contents

1. [Images and their run modes](#1-images-and-their-run-modes)
2. [Pull the image](#2-pull-the-image)
3. [Run and work in isql mode](#3-run-and-work-in-isql-mode)
   - [3.1. Running OS commands](#31-running-os-commands)
   - [3.2. Running SQL commands](#32-running-sql-commands)
4. [Run and work in shell mode](#4-run-and-work-in-shell-mode)
   - [4.1. Running OS commands](#41-running-os-commands)
   - [4.2. Running SQL commands](#42-running-sql-commands)
5. [Finishing work with the container](#5-finishing-work-with-the-container)

## 1. Images and their run modes

Docker/Podman images with a preinstalled DBVM DBMS are available:

| OS inside the container | Image |
|---|---|
| Astra Linux Community Edition 2.12.46 | `registry.dbvm.com/dbvm-astralinux-2.12.46` |
| Redos Linux 7.3 | `registry.dbvm.com/dbvm-redos-7.3` |

Docker and Podman use the same image format, so `podman` can be substituted for
`docker` in the commands.

The run mode is set by the `MODE` variable (case-sensitive):

- `MODE=isql` — after the database is created and started, an isql client
  connected to the database is opened;
- `MODE=shell` — after the database is created and started, an OS shell is
  opened; connect to the database with `isql -sysdba -u sys -p manager`.

## 2. Pull the image

```bash
docker pull registry.dbvm.com/dbvm-astralinux-2.12.46
```

Check that the image is in the local registry:

```bash
docker image ls | grep dbvm
```

## 3. Run and work in isql mode

```bash
docker run --name dbvm-astralinux -it --rm -e MODE=isql -u altibase registry.dbvm.com/dbvm-astralinux-2.12.46
```

The console shows the database being created and started, then the `iSQL>`
prompt appears.

Flags of the command:

- `run` — create and start the container;
- `--name dbvm-astralinux` — container name;
- `-it` — interactive mode with a terminal;
- `--rm` — remove the container on exit;
- `-e MODE=isql` — open the client automatically after the database starts;
  the value is case-sensitive;
- `-u altibase` — user inside the container;
- `registry.dbvm.com/dbvm-astralinux-2.12.46` — image name.

A successful start is marked by `[SUCCESS]` messages during database creation,
`--- STARTUP Process SUCCESS ---` and the `iSQL>` prompt:

```text
[CM] Listener started : TCP on port 20300 [IPV4]
[CM] Listener started : UNIX
[CM] Listener started : IPC
[RP] Initialization : [PASS]
--- STARTUP Process SUCCESS ---
Command executed successfully.
...
iSQL>
```

> **Warning:** the `--rm` flag removes the container on exit, along with the
> data created inside it. This is acceptable for a demo; to keep the data, run
> the container without `--rm`.

### 3.1. Running OS commands

OS commands are run from the `iSQL>` prompt with `!`: everything after the
exclamation mark is passed to the container shell.

```text
!ls -l $ALTIBASE_HOME/dbs/system001.dbf
!hostname
```

```text
-rw-r----- 1 altibase altibase 104865792 Nov 25 08:18 /home/altibase/altibase_home/dbs/system001.dbf
869c1c78b4ca
```

The hostname and file size are different in each container.

### 3.2. Running SQL commands

At the `iSQL>` prompt, run:

```sql
select * from tab;
select * from v$tab;
set vertical on;
select * from v$version;
```

`tab` lists system tables (`DBA_USERS_`, `SYS_AUDIT_` and others), `v$tab` lists
performance views (`V$ACCESS_LIST`, `V$ALLCOLUMN`, `V$ARCHIVE` and others). After
`set vertical on`, the version is printed line by line:

```text
PRODUCT_VERSION         : 7.3.0.0.0
...
PROTOCOL_VERSION        : 7.1.8
REPL_PROTOCOL_VERSION   : 7.4.8
```

See the [isql reference](../reference/utilities/isql.md) for details.

End the session:

```sql
exit;
```

## 4. Run and work in shell mode

```bash
docker run --name dbvm-astralinux -it --rm -e MODE=shell -u altibase registry.dbvm.com/dbvm-astralinux-2.12.46
```

The console shows the database being created and started, then an OS shell
prompt appears.

Flags of the command:

- `run` — create and start the container;
- `--name dbvm-astralinux` — container name;
- `-it` — interactive mode with a terminal;
- `--rm` — remove the container on exit;
- `-e MODE=shell` — open an OS shell after the database starts;
  the value is case-sensitive;
- `-u altibase` — user inside the container;
- `registry.dbvm.com/dbvm-astralinux-2.12.46` — image name.

> **Warning:** `--rm` removes the container on exit, together with the data
> created inside it.

A successful start is marked by `[SUCCESS]` messages during database creation,
`--- STARTUP Process SUCCESS ---` and an OS shell prompt:

```text
[CM] Listener started : TCP on port 20300 [IPV4]
[CM] Listener started : UNIX
[CM] Listener started : IPC
[RP] Initialization : [PASS]
--- STARTUP Process SUCCESS ---
Command executed successfully.
...
altibase@<container>:~$
```

This mode is suitable for editing the database configuration or for other OS
tasks (see 4.1).

### 4.1. Running OS commands

In shell mode, check the environment and server state. `ALTIBASE_HOME` must
point to the installed DBMS directory, the database file must exist, and the
server process must be running:

```bash
echo "$ALTIBASE_HOME"
ls -l "$ALTIBASE_HOME/dbs/system001.dbf"
ps -ef | grep '[a]ltibase'
```

The first command prints the DBMS home, the second shows the database file,
and the third shows the server process. If the process is missing, check the
server with `server status`.

### 4.2. Running SQL commands

Connect to the database from the shell:

```bash
isql -sysdba -u sys -p manager
```

Flags of the command:

- `-sysdba` — connect in SYSDBA mode;
- `-u sys` — database user;
- `-p manager` — user password.

After connecting to the database, run a check query at the `iSQL>` prompt:

```sql
select PRODUCT_VERSION from V$VERSION;
```

```text
PRODUCT_VERSION
---------------
7.3.0.0.0
1 row selected.
```

End the isql session:

```sql
exit;
```

Then exit the container shell:

```bash
exit
```

## 5. Finishing work with the container

The examples above use `--rm`, so the container is removed automatically.

> **Warning:** `docker rm` removes the container and all data inside it.

If you omitted the flag, stop and remove the container manually:

```bash
docker stop dbvm-astralinux
docker rm dbvm-astralinux
```

The image can be removed from the local registry when it is no longer needed:

```bash
docker rmi registry.dbvm.com/dbvm-astralinux-2.12.46
```

Next — [First database](first-database.md).

[Back to section](README.md) · [Home](../README.md)
