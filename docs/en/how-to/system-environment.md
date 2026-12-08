[Back to section](README.md) · [Home](../README.md)

# System environment setup

Preparing the operating system for DBVM: Linux kernel parameters, system
resource limits (ulimit), environment variables, and systemd service
configuration for production operation.

## Contents

1. [Kernel parameters (sysctl)](#1-kernel-parameters-sysctl)
2. [Environment variables](#2-environment-variables)
3. [System limits](#3-system-limits)
4. [Open-file limit (FD_SETSIZE)](#4-open-file-limit-fd_setsize)
5. [Checking the running process](#5-checking-the-running-process)
6. [Combining manual start and systemd](#6-combining-manual-start-and-systemd)

## 1. Kernel parameters (sysctl)

With the default DBVM configuration, no kernel parameter changes are required —
the standard values of modern Linux distributions are sufficient.

Minimum IPC requirements with the default configuration (one IPC channel):

| Parameter | Minimum value | Description |
|---|---|---|
| `kernel.shmmax` | 65552 (bytes) | Maximum size of one shared memory segment |
| `kernel.shmmni` | 1 | Maximum number of shared memory segments |
| `kernel.sem` | `6 6 2 1` | Semaphore parameters (`semmsl`, `semmns`, `semopm`, `semmni`) |

### High-load configuration

If `IPC_CHANNEL_COUNT` is increased to N, each additional channel requires
about 64 KB of shared memory, 6 semaphores, and 1 semaphore array. In addition,
for servers with large in-memory tables, it is recommended to minimize the use
of the swap file.

Change IPC parameters only if the current values are below the minimums:
`kernel.shmmax` — 65552 bytes, `kernel.shmmni` — 1, `kernel.sem` —
`6 6 2 1`. On modern 64-bit systems they are usually higher; do not lower
them. Check the current values:

```bash
sysctl kernel.shmmax kernel.shmall kernel.shmmni kernel.sem
```

> **Example:** on Rocky Linux 9, the default values are usually already high:
> `kernel.shmmax = 18446744073692774399`,
> `kernel.shmall = 18446744073692774399`,
> `kernel.shmmni = 4096`,
> `kernel.sem = 32000 1024000000 500 32000`. These values are above the
> minimums, so IPC parameters usually do not need to be changed on Rocky
> Linux 9.

If a parameter is below the minimum or you need to increase the default OS
values, increase it in `/etc/sysctl.d/99-dbvm.conf`. Open the file:

```bash
sudoedit /etc/sysctl.d/99-dbvm.conf
```

Add only the required lines, for example:

```ini
kernel.shmmax = 65552
kernel.shmmni = 1
kernel.sem = 6 6 2 1
```

To reduce the intensity of page eviction to swap, you can add:

```ini
vm.swappiness = 1
```

To apply the settings without rebooting the server, run:

```bash
sudo sysctl --system
```

## 2. Environment variables

Environment variable mechanisms differ depending on how the server is started:
the systemd service does not read shell profiles (`/etc/profile` and
`/etc/profile.d/*`), and a manual start does not use systemd configuration
files.

In the examples below, `JAVA_HOME` is shown for RHEL-derived distributions. On
Debian 12 and Astra Linux, the path is usually
`/usr/lib/jvm/java-17-openjdk-amd64`. Check the actual Java installation
directory:

```bash
dirname "$(dirname "$(readlink -f "$(command -v java)")")"
```

### For manual start and administrator work

Base variables (`ALTIBASE_HOME`, `PATH`, `LD_LIBRARY_PATH`) are set by the
system profile `/etc/profile.d/dbvm.sh` (or
`/etc/profile.d/dbvm-client.sh` on a client host), which is installed from the
package.

> **Warning:** do not edit `/etc/profile.d/dbvm.sh` directly — the file is
> overwritten when the package is updated.

To add custom variables (for example, client encoding or the Java path for
DB Link), create a separate file `/etc/profile.d/zz-dbvm-local.sh` with mode
`0644`:

```bash
sudo tee /etc/profile.d/zz-dbvm-local.sh >/dev/null <<'EOF'
export ALTIBASE_NLS_USE=UTF8
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk
EOF
sudo chmod 0644 /etc/profile.d/zz-dbvm-local.sh
```

Run `source /etc/profile.d/dbvm.sh` (or
`source /etc/profile.d/dbvm-client.sh` on a client host) or
`source /etc/profile.d/zz-dbvm-local.sh`, or log in again.

### For the systemd service

Environment variables for the background service are set in
`/etc/dbvm/dbvm.env`. The file uses strict `KEY=VALUE` syntax: the `export`
keyword and variable substitutions such as `$PATH` are not supported.

Example contents of `/etc/dbvm/dbvm.env`:

```ini
# Example contents of /etc/dbvm/dbvm.env
ALTIBASE_NLS_USE=UTF8
JAVA_HOME=/usr/lib/jvm/java-17-openjdk
```

After changing the file, restart the service to apply the settings:

```bash
sudo systemctl restart dbvm.service
```

## 3. System limits

System limit mechanisms differ depending on how the server is started: the
systemd service does not read `/etc/security/limits.conf` or
`/etc/security/limits.d/*`, and a manual start does not use systemd unit
limits.

### For manual start and administrator work

When the DBMS is started manually (`server start`), the process inherits the
`ulimit` limits of the `dbvm` user's interactive session.

Create `/etc/security/limits.d/99-dbvm.conf`:

```ini
dbvm soft nofile 65536
dbvm hard nofile 65536
dbvm soft nproc 65536
dbvm hard nproc 65536
dbvm soft stack unlimited
dbvm hard stack unlimited
dbvm soft fsize unlimited
dbvm hard fsize unlimited
```

The PAM module applies these limits when a login session is opened, including
switching the user with `su` and the `-` flag (login shell).

Check that the limits are applied as the `dbvm` user:

```bash
su - dbvm -c 'ulimit -n; ulimit -u; ulimit -s; ulimit -f'
```

The expected output is `65536`, `65536`, `unlimited`, `unlimited`.

This guide uses one consistent method: `su - dbvm`. If you use
`sudo -i -u dbvm` instead, verify that `pam_limits.so` is enabled for `sudo`.

### For the systemd service

The systemd service ignores `/etc/security/limits.conf` and
`/etc/security/limits.d/*`. All service limits are set in the unit file
parameters.

The base file `/usr/lib/systemd/system/dbvm.service` is supplied with the
package and already contains `LimitNOFILE=65536`. Do not edit it directly so
that the changes are not lost when the package is updated. Use the override
mechanism (drop-in):

```bash
sudo systemctl edit dbvm.service
```

In the editor that opens, add a `[Service]` section with the required
parameters:

```ini
[Service]
# System limits (similar to limits.conf)
LimitNPROC=65536
LimitSTACK=infinity
LimitFSIZE=infinity

# Control group task limit (cgroups)
TasksMax=infinity

# Protecting the DBMS process from forced termination by the OOM killer
OOMScoreAdjust=-900

# Increasing startup and shutdown timeouts for large memory databases
# (in seconds)
TimeoutStartSec=600
TimeoutStopSec=600
```

Save the changes, reload the daemon configuration, and restart the service:

```bash
sudo systemctl daemon-reload
sudo systemctl restart dbvm.service
```

> **Note:** do not set `LimitCORE=infinity` on production servers with a large
> amount of memory. On a crash, the kernel will try to dump the entire shared
> memory area (memory database) to disk, which can completely exhaust free
> disk space.

## 4. Open-file limit (FD_SETSIZE)

In PAM and systemd settings, `nofile` (`LimitNOFILE`) is recommended to be
65536 (and not lower than 1024) as an upper bound for the shell and child
utilities.

However, the `altibase` server process forcibly sets its own soft and hard
`RLIMIT_NOFILE` limit to the system constant `FD_SETSIZE` (1024 on Linux
x86-64) at startup.

- The actual open-file descriptor limit of the `altibase` process will always
  be 1024, even if the system limit is 65536.
- Do not increase `MAX_CLIENT` in `altibase.properties` above 1000 without
  rebuilding the DBMS with a larger `FD_SETSIZE`. Raising OS limits does not
  expand this boundary.

## 5. Checking the running process

To verify that the settings were applied to the running DBMS process (and not
only to the shell), check its parameters through the `/proc` filesystem.

1. Determine the PID of the main `altibase` process.

   With systemd:

   ```bash
   pid=$(systemctl show dbvm.service -p MainPID --value)
   ```

   With a manual start:

   ```bash
   pid=$(ps -eo pid,comm | awk '$2 == "altibase" {print $1; exit}')
   ```

2. Check the process limits:

   ```bash
   cat "/proc/$pid/limits"
   ```

   The relevant lines:

   ```bash
   grep -E 'Max open files|Max processes|Max stack size|Max file size' \
       "/proc/$pid/limits"
   ```

3. Check the actual number of open descriptors:

   ```bash
   ls "/proc/$pid/fd" | wc -l
   ```

## 6. Combining manual start and systemd

Do not start the server manually if it is already running under systemd, and
vice versa. Before switching methods, stop the server:

```bash
sudo systemctl stop dbvm.service
```

or

```bash
su - dbvm -c 'server stop'
```

Starting both at the same time may cause a lock-file conflict and data
corruption. If the server was started manually, `systemctl status
dbvm.service` shows `inactive`; this is expected.

## Related documents

- [Installation](install.md) — installing packages and creating the database.
- [Configuration](configure.md) — `altibase.properties` parameters.
- [server](../reference/utilities/server.md) — starting and stopping the
  server.
- [isql](../reference/utilities/isql.md) — connecting and running queries.
- [Troubleshooting](troubleshooting.md) — analyzing startup and logs.

[Back to section](README.md) · [Home](../README.md)
