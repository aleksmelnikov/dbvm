[Back to section](README.md) · [Home](../README.md)

# Installation

Installing DBVM: system preparation, server and client installation, database
creation, starting the service with systemd, and verification.

## Contents

1. [System requirements](#1-system-requirements)
2. [Supported operating systems](#2-supported-operating-systems)
3. [Package contents](#3-package-contents)
4. [Installing the server and client](#4-installing-the-server-and-client)
5. [System environment setup](#5-system-environment-setup)
6. [Creating the database](#6-creating-the-database)
7. [Starting the service](#7-starting-the-service)
8. [Standard packages](#8-standard-packages)
9. [Verification](#9-verification)
10. [Client on a separate host](#10-client-on-a-separate-host)
11. [Network and ports](#11-network-and-ports)
12. [Upgrade](#12-upgrade)
13. [Removal](#13-removal)
14. [Common errors](#14-common-errors)
15. [Related documents](#15-related-documents)

## 1. System requirements

- x86-64 (amd64) platform.
- At least 1 CPU core.
- At least 1 GB of RAM; 4 GB is recommended for the default DBVM
  configuration. The required amount of memory depends on the configured
  values of `MEM_MAX_DB_SIZE`, `BUFFER_AREA_SIZE`, and the number of client
  sessions.
- At least 2 GB of free disk space for installation and the initial database.
  The required disk space depends on the amount of data, `LOG_FILE_SIZE`, the
  number of log files, and archived logs.
- A free TCP port 20300 or another port for `PORT_NO`.
- Linux operating system.
- root or `sudo` privileges.
- systemd for running the server as a service.

## 2. Supported operating systems

DBMS packages are available for the following operating systems:

| OS | Format | Architecture | Package manager |
|---|---|---|---|
| Rocky Linux 9 | RPM | `x86_64` | `dnf` |
| Rocky Linux 10 | RPM | `x86_64` | `dnf` |
| RED OS 8 | RPM | `x86_64` | `dnf` |
| RED OS 7.3 | RPM | `x86_64` | `dnf` |
| Debian 12 | DEB | `amd64` | `apt` |
| Debian 13 | DEB | `amd64` | `apt` |
| Ubuntu 24.04 LTS | DEB | `amd64` | `apt` |
| Astra Linux 1.7 | DEB | `amd64` | `apt` |
| Astra Linux 1.8 | DEB | `amd64` | `apt` |

Check the OS version and architecture:

```bash
cat /etc/os-release
uname -m
```

Package names are fixed: `dbvm-server` and `dbvm-client`. The product version
and package release are stored in the file name and package metadata.

## 3. Package contents

| Package | Contents |
|---|---|
| `dbvm-server` | Server, utilities (including `isql`), libraries, systemd unit, profile, DB Link components |
| `dbvm-client` | Client utilities, libraries, headers, JDBC files, profile |

The server package creates the `dbvm` user with home directory `/home/dbvm`
and the `/bin/bash` shell, and the `dbvm` group. The client package creates
only the `dbvm` group. No password is set by default: use `su - dbvm` from
root, or set a password with `passwd dbvm` for direct login.

Package upgrades do not modify an existing user: the home directory, shell
and password stay unchanged. To disable login, run
`usermod -s /sbin/nologin dbvm`: systemd continues to work, and manual
start uses `su -s /bin/bash - dbvm`.

Installation does not start or enable the service and does not create a
database. These steps are performed separately.

The main directories for version 7.3:

| Purpose | Path |
|---|---|
| Server software | `/usr/lib/dbvm/7.3/server` |
| Client software | `/usr/lib/dbvm/7.3/client` |
| Server configuration | `/etc/dbvm/7.3/server` |
| Client configuration | `/etc/dbvm/7.3/client` |
| Server data | `/var/lib/dbvm/7.3/server` |
| Server logs | `/var/log/dbvm/7.3/server` |
| Administrator home directory | `/home/dbvm` |
| Server profile | `/etc/profile.d/dbvm.sh` |
| Client profile | `/etc/profile.d/dbvm-client.sh` |
| systemd unit | `/usr/lib/systemd/system/dbvm.service` |
| Service environment | `/etc/dbvm/dbvm.env` |

Replace `7.3` with the installed DBVM version.

## 4. Installing the server and client

Packages are distributed as files; no repository is required. Install the
server and client packages. The client package on the server is needed for
client utilities and JDBC.

RPM:

```bash
sudo dnf install ./dbvm-server-*.rpm ./dbvm-client-*.rpm
```

DEB:

```bash
sudo apt update
sudo apt install ./dbvm-server_*.deb ./dbvm-client_*.deb
```

If the directory contains several versions, specify the exact file names.
Package dependencies are installed automatically.

Verify the installation:

```bash
rpm -q dbvm-server dbvm-client
```

```bash
dpkg -l dbvm-server dbvm-client
```

## 5. System environment setup

Kernel parameters, system limits, environment variables, and systemd setup are
described in [system environment setup](system-environment.md).

Before starting the service, check:

- kernel and IPC parameters;
- limits for manual start or systemd;
- environment variables;
- the actual open-file limit of the `altibase` process.

## 6. Creating the database

The database is created by the `dbvm` user while the server is stopped. From
root:

```bash
su - dbvm
cd "$ALTIBASE_HOME"
server create UTF8 UTF8
exit
```

The first `UTF8` is the database character set, the second is the national
character set. The command creates a database with the default parameters and
is executed once during initial creation.

Before creating the database, you can change parameters in
`/etc/dbvm/7.3/server/altibase.properties`, for example the port and memory
settings. Some parameters are fixed when the database is created and cannot
be changed afterwards. The complete list is in the
[configuration reference](../reference/configuration.md).

> **Warning:** do not run `server create` again for an existing database. To
> start an existing database, use `server start` or
> `systemctl start dbvm.service`.

## 7. Starting the service

Enable and start the service:

```bash
sudo systemctl enable --now dbvm.service
```

Check the state:

```bash
sudo systemctl status dbvm.service --no-pager
```

The service runs as the `dbvm` user, starts the server with `server start`,
and stops it with `server stop`. To view startup messages:

```bash
sudo journalctl -u dbvm.service -n 50 --no-pager
```

Additional service environment variables are set in `/etc/dbvm/dbvm.env`.
After changing the file, restart the service:

```bash
sudo systemctl restart dbvm.service
```

## 8. Standard packages

After the first start of the created database, install the standard PL/SQL
packages. The `catproc.sql` script installs the following system packages:

- `DBMS_*`: `DBMS_ALERT`, `DBMS_APPLICATION_INFO`, `DBMS_CONCURRENT_EXEC`,
  `DBMS_LOCK`, `DBMS_METADATA`, `DBMS_OUTPUT`, `DBMS_RANDOM`,
  `DBMS_RECYCLEBIN`, `DBMS_SHARD`, `DBMS_SHARD_GET_DIAGNOSTICS`,
  `DBMS_SQL`, `DBMS_SQL_PLAN_CACHE`, `DBMS_STANDARD`, `DBMS_STATS`,
  `DBMS_UTILITY`;
- `STANDARD` and `SYS_*`: `STANDARD`, `SYS_CONTEXT`, `SYS_SPATIAL`;
- `UTL_*`: `UTL_COPYSWAP`, `UTL_FILE`, `UTL_RAW`, `UTL_SHARD_ONLINE_REBUILD`,
  `UTL_SMTP`, `UTL_TCP`.

```bash
su - dbvm
is -sysdba -f "$ALTIBASE_HOME/packages/catproc.sql"
exit
```

## 9. Verification

The user who works with the DBMS must be a member of the `dbvm` group. Add the
user and log in again:

```bash
sudo usermod -aG dbvm dbadmin
```

Verify a TCP connection as a user from the `dbvm` group:

```bash
source /etc/profile.d/dbvm.sh
isql -s 127.0.0.1 -port 20300 -u sys -p MANAGER
```

```sql
select 1 from dual;
exit;
```

The expected result is `1 row selected.`.

Local administration in `SYSDBA` mode is performed as the `dbvm` user:

```bash
su - dbvm
isql -s 127.0.0.1 -u sys -p MANAGER -sysdba
exit
```

Verify that the service is active and the port is listening:

```bash
systemctl is-active dbvm.service
ss -ltnp | grep 20300
```

> **Warning:** the default `SYS` password is `MANAGER`. It is recommended to
> change it.

## 10. Client on a separate host

On a host without a server, install only the client package:

```bash
sudo dnf install ./dbvm-client-*.rpm
```

```bash
sudo apt install ./dbvm-client_*.deb
```

Add the user to the `dbvm` group and log in again:

```bash
sudo usermod -aG dbvm dbadmin
```

Load the client profile and connect to the server:

```bash
source /etc/profile.d/dbvm-client.sh
isql -s <server> -port 20300 -u <user> -p <password>
```

Remote connections use regular password authentication. `SYSDBA` mode is
intended for local administration on the server. If both the server and client
are installed on the same host, the client profile selects the server
`ALTIBASE_HOME`.

## 11. Network and ports

The port is set by `PORT_NO` in
`/etc/dbvm/7.3/server/altibase.properties`. TCP port 20300 is used by default.
The default SSL port is 20443; it is needed only when SSL is enabled.

If the server and clients are separated by a firewall, allow TCP port 20300,
and port 20443 when SSL is used. SSL configuration is described in the
[SSL/TLS reference](../reference/integrations/ssl-tls.md).

## 12. Upgrade

Back up the database before upgrading. For the backup procedure, see the
[backup and restore guide](backup-restore.md).

RPM:

```bash
sudo dnf upgrade ./dbvm-server-*.rpm ./dbvm-client-*.rpm
```

DEB:

```bash
sudo apt install ./dbvm-server_*.deb ./dbvm-client_*.deb
```

The packages preserve data and configuration. If the service was running, the
package restarts it after the upgrade.

## 13. Removal

Stop and disable the service:

```bash
sudo systemctl disable --now dbvm.service
```

Remove the packages:

```bash
sudo dnf remove dbvm-server dbvm-client
```

```bash
sudo apt remove dbvm-server dbvm-client
```

> **Warning:** removing the packages does not remove the database. Data remains
> in `/var/lib/dbvm`, logs in `/var/log/dbvm`, and part of the configuration in
> `/etc/dbvm`. If they are no longer needed, remove these directories manually
> only after taking a backup.

The `dbvm` user, the `dbvm` group and the `/home/dbvm` home directory are also
not removed when the packages are removed. If they are no longer needed,
remove them manually after removing the data:

```bash
sudo userdel -r dbvm
sudo groupdel dbvm
```

On DEB, `apt purge` also removes the generated configuration, but it does not
remove data in `/var/lib/dbvm`.

## 14. Common errors

| Symptom | Cause | Action |
|---|---|---|
| `ERR-9100B: Privilege error for sysdba user account` | `-sysdba` was run by a user other than `dbvm` | Run the command as `dbvm` or connect over TCP with a password |
| `ERR-9100B` or `Permission denied` on `server start`, `server stop`, `server status` | The command was run by a member of the `dbvm` group, not by `dbvm` | Use `systemctl` or `su - dbvm` |
| `isql: command not found` | The profile is not loaded or the user is not in `dbvm` | Log in again, run `source /etc/profile.d/dbvm.sh`, check `id` |
| The service does not start | The database was not created, the port is busy, or the configuration is invalid | Check `systemctl status`, `journalctl -u dbvm.service`, and `altibase_boot.log` |
| `ERR-313C3: Identifier must be declared` for `DBMS_OUTPUT` | The standard packages were not installed | Run `catproc.sql` while the server is running |
| The client cannot connect | The port is closed, the address is wrong, or the server is not running | Check `ss -ltnp`, the firewall, and `systemctl status dbvm.service` |
| `server create` reports that the server is running | The service is already running | Stop the service and create the database while the server is stopped |

## 15. Related documents

- [Configuration](configure.md) — `altibase.properties` parameters and how
  they are applied.
- [server](../reference/utilities/server.md) — starting, stopping, and
  creating the database.
- [isql](../reference/utilities/isql.md) — connecting and running queries.
- [Database Link](dblink.md) — DB Link and Java configuration.
- [Backup and restore](backup-restore.md) — a backup before an upgrade.
- [Troubleshooting](troubleshooting.md) — analyzing startup and logs.
- [SSL/TLS](../reference/integrations/ssl-tls.md) — secure connections.

[Back to section](README.md) · [Home](../README.md)
