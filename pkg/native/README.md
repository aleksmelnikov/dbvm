<!-- Copyright (c) 2026 DBVM (dbvm.com) -->
<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->

# Native packages

This directory builds native RPM and DEB packages for DBVM inside the target
distribution container.

In the paths below, `<source>` is the repository root: the directory that
contains `build.sh` and `pkg/`.

## Contents

1. [Prerequisites](#1-prerequisites)
2. [Quick start](#2-quick-start)
   - [2.1 Compile stage](#21-compile-stage)
   - [2.2 Package stage](#22-package-stage)
   - [2.3 Release bundle](#23-release-bundle)
   - [2.4 Release upload](#24-release-upload)
3. [Package installation](#3-package-installation)
   - [3.1 Installed package layout](#31-installed-package-layout)
   - [3.2 Runtime user and ownership](#32-runtime-user-and-ownership)
   - [3.3 Environment](#33-environment)
   - [3.4 systemd](#34-systemd)
   - [3.5 DB Link](#35-db-link)
4. [Database and client operations](#4-database-and-client-operations)
5. [SSL](#5-ssl)
6. [Validation](#6-validation)
   - [6.1 Rocky Linux (RPM)](#61-rocky-linux-rpm)
   - [6.2 Debian 12 (DEB)](#62-debian-12-deb)
   - [6.3 Installed files and environment](#63-installed-files-and-environment)
   - [6.4 Server package check](#64-server-package-check)
   - [6.5 Client package check](#65-client-package-check)
   - [6.6 Automated validation](#66-automated-validation)
7. [Demo container](#7-demo-container)
   - [7.1 Building the image](#71-building-the-image)
   - [7.2 Running the container](#72-running-the-container)
   - [7.3 Environment variables](#73-environment-variables)
   - [7.4 Verification and cleanup](#74-verification-and-cleanup)
8. [Known notes](#8-known-notes)
9. [License](#9-license)

- [Appendix A. Installed permissions](#appendix-a-installed-permissions)
  - [A.1 Users and groups](#a1-users-and-groups)
  - [A.2 Server package](#a2-server-package)
  - [A.3 Client package](#a3-client-package)
  - [A.4 Access summary](#a4-access-summary)
  - [A.5 Server manifest](#a5-server-manifest)
  - [A.6 Client manifest](#a6-client-manifest)

## 1. Prerequisites

- Docker.
- A source tree with `3rdparty/`.
- Network access for the package images (`rockylinux:9.0`, `rockylinux/rockylinux:10.0`,
  `registry.red-soft.ru/ubi8/ubi:8.0.3-260922-amd64`,
  `registry.red-soft.ru/ubi7/ubi:7.3.7-260907`, `debian:12.0`, `debian:13.0`,
  `ubuntu:noble-20240423`,
  `registry.astralinux.ru/astra/ubi17:1.7.1-mg13.1.2`,
  `registry.astralinux.ru/astra/ubi18:1.8.1`).

## 2. Quick start

Build and package all targets from the repository root:

```bash
./release_packages.sh --version 7.3.0 --release 1
```

The script runs, in table order, one compile and one package stage per
target. Current targets:

1. Rocky Linux 9: compile, then RPM.
2. Rocky Linux 10: compile, then RPM.
3. RED OS 8: compile, then RPM.
4. RED OS 7.3: compile, then RPM.
5. Debian 12: compile, then DEB.
6. Debian 13: compile, then DEB.
7. Ubuntu 24.04 LTS: compile, then DEB.
8. Astra Linux 1.7: compile, then DEB.
9. Astra Linux 1.8: compile, then DEB.

The target metadata is defined in `pkg/native/docker/targets.sh`: image
tags, Dockerfiles, output subdirectory, RPM dist tag, Debian release tag,
release groups and the clean test image. Add a row there after adding the
Dockerfiles for a new target.

By default the `release` group is built. Select a subset with `--group` or
`--target`; `--skip-compile` packages the current staging and requires exactly
one target:

```bash
./release_packages.sh --version 7.3.0 --release 1 --group certified
./release_packages.sh --version 7.3.0 --release 1 --target redos8
./release_packages.sh --version 7.3.0 --release 1 --target redos8 --skip-compile
```

Packages are written to `<source>/target/packages`:

```text
<source>/target/packages/rpm/el9/
<source>/target/packages/rpm/el10/
<source>/target/packages/rpm/red80/
<source>/target/packages/rpm/red73/
<source>/target/packages/deb/debian12/
<source>/target/packages/deb/debian13/
<source>/target/packages/deb/ubuntu24/
<source>/target/packages/deb/astra1.7/
<source>/target/packages/deb/astra1.8/
```

The order matters: every compile stage rewrites `altipkgdir_server` and
`altipkgdir_client` in the source tree, so the packages for a target must be
built before the next target is compiled. The script stops on the first error.

`release_packages.sh` consists of two steps, [2.1 Compile stage](#21-compile-stage)
and [2.2 Package stage](#22-package-stage), which are described below.

### 2.1 Compile stage

This is the first step of `release_packages.sh`, run once per target:

```bash
./pkg/native/docker/docker_compile.sh --target rocky9
./pkg/native/docker/docker_compile.sh --target debian12
```

The script builds the compile image, mounts the source tree at `/dbvm`
read-write, runs `./build.sh`, then `make dist_server dist_client`. Without
`--jobs`, `build.sh` uses all available cores; pass `--jobs N` only to limit
parallelism. It produces, in the source tree root:

```text
<source>/altipkgdir_server
<source>/altipkgdir_client
```

`build.sh` builds the pinned dependencies from `3rdparty/` into `target/dep`;
they are not installed from distribution packages.

Options:

```text
--target TARGET            target key from targets.sh (default: first entry)
--source DIR               repository root
--jobs N                   parallel build jobs
```

The compile image substitutes Clang for GCC through `/usr/local/bin/gcc` and
`/usr/local/bin/g++` symlinks.

### 2.2 Package stage

This is the second step of `release_packages.sh`, run after the matching
compile stage:

```bash
./pkg/native/docker/docker_package.sh \
    --target rocky9 --format rpm --version 7.3.0 --release 1

./pkg/native/docker/docker_package.sh \
    --target debian12 --format deb --version 7.3.0 --release 1
```

The script runs the packaging tools in the target-distribution container. It
consumes the `altipkgdir_server` and `altipkgdir_client` directories produced
by the compile stage, runs `pkg/native/stage.sh` for each component and then
RPM/DEB packaging. The packages are written to `<source>/target/packages` on
the host; the container is removed after the run and keeps no artifacts.

For a direct host run, the host and staging must match the target
distribution. From the repository root:

```bash
./pkg/native/package.sh --format rpm --version 7.3.0 --release 1 \
    --rpm-dist el9 --packages-dir target/packages/rpm/el9

./pkg/native/package.sh --format deb --version 7.3.0 --release 1 \
    --deb-dist deb12 --packages-dir target/packages/deb/debian12
```

The default staging roots are `altipkgdir_server` and `altipkgdir_client` in
the repository root. Use `--server-root` and `--client-root` when they are
elsewhere.

Options:

```text
--target TARGET            one target from targets.sh (default: all)
--format rpm|deb|all       package format (default: all)
--source DIR               repository root
--packages-dir DIR         output directory (default: target/packages)
--version VERSION          required, for example 7.3.0
--release RELEASE          required, for example 1
```

Output (relative to the source tree):

```text
<source>/target/packages/rpm/el9/dbvm-server-<version>-<release>.el9.x86_64.rpm
<source>/target/packages/rpm/el9/dbvm-client-<version>-<release>.el9.x86_64.rpm
<source>/target/packages/rpm/el10/dbvm-server-<version>-<release>.el10.x86_64.rpm
<source>/target/packages/rpm/el10/dbvm-client-<version>-<release>.el10.x86_64.rpm
<source>/target/packages/rpm/red80/dbvm-server-<version>-<release>.red80.x86_64.rpm
<source>/target/packages/rpm/red80/dbvm-client-<version>-<release>.red80.x86_64.rpm
<source>/target/packages/rpm/red73/dbvm-server-<version>-<release>.el7.x86_64.rpm
<source>/target/packages/rpm/red73/dbvm-client-<version>-<release>.el7.x86_64.rpm
<source>/target/packages/deb/debian12/dbvm-server_<version>-<release>+deb12_amd64.deb
<source>/target/packages/deb/debian12/dbvm-client_<version>-<release>+deb12_amd64.deb
<source>/target/packages/deb/debian13/dbvm-server_<version>-<release>+deb13_amd64.deb
<source>/target/packages/deb/debian13/dbvm-client_<version>-<release>+deb13_amd64.deb
<source>/target/packages/deb/ubuntu24/dbvm-server_<version>-<release>+ubuntu24_amd64.deb
<source>/target/packages/deb/ubuntu24/dbvm-client_<version>-<release>+ubuntu24_amd64.deb
<source>/target/packages/deb/astra1.7/dbvm-server_<version>-<release>+astra1.7_amd64.deb
<source>/target/packages/deb/astra1.7/dbvm-client_<version>-<release>+astra1.7_amd64.deb
<source>/target/packages/deb/astra1.8/dbvm-server_<version>-<release>+astra1.8_amd64.deb
<source>/target/packages/deb/astra1.8/dbvm-client_<version>-<release>+astra1.8_amd64.deb
```

The Debian package version includes the target release tag, for example
`7.3.0-1+deb12`. This keeps the artifact name self-describing and prevents
version collisions if packages for several Debian releases are kept together.

These are build artifacts, not installed files; they are not under
`ALTIBASE_HOME`.

### 2.3 Release bundle

`release-bundle.sh` collects the packages from `target/packages` into one
flat release directory:

```bash
./pkg/native/release-bundle.sh --version 7.3.0
```

The release defaults to `1.g<short-git-hash>` and the output directory to
`release/<version>-<release>`. The directory contains:

```text
release/<version>-<release>/
├── *.rpm, *.deb          all packages, without subdirectories
├── SHA256SUMS            checksums for the flat package set
├── MANIFEST.txt          version, release, commit, package count, targets
├── RELEASE_NOTES.md      release description
└── release-upload.sh     upload helper
```

Packages are copied by default; `--hardlink` uses hard links instead.

Options:

```text
--version VERSION   required, for example 7.3.0
--release RELEASE   default: 1.g<short-git-hash>
--output DIR        default: release/<version>-<release>
--copy              copy packages (default)
--hardlink          use hard links
--force             replace an existing release directory
```

`--force` removes the target directory only if it already contains
`MANIFEST.txt`, so it will not delete an arbitrary directory by mistake.

Verify the bundle:

```bash
cd release/7.3.0-1.g<hash>
sha256sum -c SHA256SUMS
```

### 2.4 Release upload

The generated `release-upload.sh` uploads the flat asset set to GitHub and
SourceCraft. Dry-run is the default:

```bash
cd release/7.3.0-1.g<hash>
./release-upload.sh --all
```

Upload for real:

```bash
./release-upload.sh --all --apply
```

The script checks `SHA256SUMS`, validates the local and remote Git tag, and
applies the platform size limits before creating anything:

- GitHub: 2 GB per asset;
- SourceCraft: 100 MB per asset and 1 GB total for release assets in the
  organization.

A tag must exist locally and on the target remote before `--apply`:

```bash
git tag -f v7.3.0-1.g<hash> <commit>
git push github v7.3.0-1.g<hash>
git push origin v7.3.0-1.g<hash>
```

Requirements:

- GitHub CLI `gh` authenticated against the GitHub repository;
- SourceCraft CLI `src` authenticated and updated;
- `git` access to both remotes.

Repository names and tag-check remotes can be overridden with `GH_REPO`,
`SC_REPO`, `GH_REMOTE` and `SC_REMOTE`. If the release directory is outside
the Git work tree, set `DBVM_REPO_ROOT` to the repository root.

Upload only one platform:

```bash
./release-upload.sh --github --apply
./release-upload.sh --sourcecraft --apply
```

## 3. Package installation

### 3.1 Installed package layout

The server component:

```text
/usr/lib/dbvm/7.3/server          ALTIBASE_HOME
  bin/                            altibase, server, isql, iloader, ...
  lib/
  conf      -> /etc/dbvm/7.3/server
  dbs       -> /var/lib/dbvm/7.3/server/dbs
  xlogs     -> /var/lib/dbvm/7.3/server/xlogs
  arch_logs -> /var/lib/dbvm/7.3/server/arch_logs
  logs      -> /var/log/dbvm/7.3/server/logs
  trc       -> /var/log/dbvm/7.3/server/trc

/etc/dbvm/7.3/server              configuration
/etc/dbvm/dbvm.env                optional systemd environment
/etc/profile.d/dbvm.sh            login environment
/var/lib/dbvm/7.3/server/         data
/var/log/dbvm/7.3/server/         logs and trace files
/usr/lib/systemd/system/dbvm.service
/usr/share/doc/dbvm-server/
```

The client component:

```text
/usr/lib/dbvm/7.3/client          ALTIBASE_HOME
  bin/                            is, isql, iloader, ...
  lib/
  include/
  sample/
  conf      -> /etc/dbvm/7.3/client

/etc/dbvm/7.3/client              client configuration
/etc/profile.d/dbvm-client.sh     login environment for client-only hosts
/usr/share/doc/dbvm-client/
```

### 3.2 Runtime user and ownership

The server package creates the `dbvm` user and group. The user is a regular
account with home `/home/dbvm` and shell `/bin/bash`. No password is set by
default: root can use `su - dbvm`, or set one with `passwd dbvm`. Package
upgrades do not modify an existing user's home, shell or password. RPM
applies the final ownership and modes from `%attr` during unpack; DEB applies
them in `postinst`.

The server home directory itself is owned by `dbvm`: Altibase `isql -sysdba`
compares the caller UID with the owner of `$ALTIBASE_HOME`. Binaries and
libraries inside the home stay `root:dbvm`.

See [Appendix A. Installed permissions](#appendix-a-installed-permissions)
for the runtime user, group policy, and the full ownership and mode manifest
for both packages.


### 3.3 Environment

The server profile sets:

```sh
ALTIBASE_HOME=/usr/lib/dbvm/7.3/server
LD_LIBRARY_PATH=$ALTIBASE_HOME/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}
PATH=$ALTIBASE_HOME/bin:$PATH
```

The client profile sets the same variables for `/usr/lib/dbvm/7.3/client`, but
only when the server home is absent. If both packages are installed, the server
home is authoritative and covers all client tools.

Profiles are read by login shells. In an already running shell, update the
environment explicitly:

```bash
source /etc/profile.d/dbvm.sh
```

or for a client-only host:

```bash
source /etc/profile.d/dbvm-client.sh
```

The packages print the same hint after installation.

### 3.4 systemd

The server unit is `/usr/lib/systemd/system/dbvm.service`. It runs as `dbvm` and
uses:

```ini
Environment=HOME=/home/dbvm
Environment=ALTIBASE_HOME=/usr/lib/dbvm/7.3/server
Environment=LD_LIBRARY_PATH=/usr/lib/dbvm/7.3/server/lib
EnvironmentFile=-/etc/dbvm/dbvm.env
```

`/etc/dbvm/dbvm.env` is optional and is used for service-only variables. DB
links (`altilinker`) require Java 8 or newer; no JRE is shipped. Set
`JAVA_HOME` there when the service needs it:

```sh
JAVA_HOME=/usr/lib/jvm/java-17-openjdk
```

Then:

```bash
systemctl daemon-reload
systemctl restart dbvm
```

The service is not enabled or started automatically on first install. Create
the database explicitly.

### 3.5 DB Link

The server package includes the AltiLinker runtime and the JDBC drivers used
for DB Link to Altibase:

```text
/usr/lib/dbvm/7.3/server/bin/altilinker.jar
/usr/lib/dbvm/7.3/server/lib/Altibase.jar
/usr/lib/dbvm/7.3/server/lib/Altibase7_3.jar
/usr/lib/dbvm/7.3/server/lib/Altibase_t.jar
```

`/etc/dbvm/7.3/server/dblink.conf` is seeded from `dblink.conf.sample`.
`ALTILINKER_ENABLE` remains `0` until the administrator configures `TARGETS`
and enables it. DB Link also requires:

- Java 8 or newer; set `JAVA_HOME` in `/etc/dbvm/dbvm.env` for the service;
- `DBLINK_ENABLE = 1` in `altibase.properties`; the package default is `0`
  and the administrator enables it explicitly;
- an administrator-supplied JDBC driver for non-Altibase targets.

The `dbvm` group can read and execute the AltiLinker files, but cannot modify
them.

## 4. Database and client operations

Server operations, after loading the server profile
(`/etc/profile.d/dbvm.sh`):

```bash
server create UTF8 UTF8
server start
isql -s 127.0.0.1 -u sys -p MANAGER -sysdba
server stop
```

Client operations on a client-only host, after loading the client profile
(`/etc/profile.d/dbvm-client.sh`):

```bash
isql -s <server-address> -port 20300 -u sys -p MANAGER
```

`isql` with `-sysdba` and a server name of `localhost` or `127.0.0.1` uses the
UNIX domain socket by design. The socket exists in the server home, not in the
client home. For a remote client, use the server host name or IP address; then
the connection uses TCP. On the server host, local `sysdba` administration is
done through the server home (the server profile selects it).

## 5. SSL

OpenSSL is loaded at runtime with `dlopen("libssl.so")` and
`dlopen("libcrypto.so")`. The runtime packages provide only versioned sonames,
so the packages depend on the development packages that provide the unversioned
symlinks:

```text
RPM: openssl-devel
DEB: libssl-dev
```

Both are standard distribution packages. The server and client use the system
OpenSSL 3.

Typical server configuration:

```properties
SSL_ENABLE = 1
SSL_PORT_NO = 20443
SSL_CLIENT_AUTHENTICATION = 0
SSL_CA = ?/cert/ca-cert.pem
SSL_CERT = ?/cert/server-cert.pem
SSL_KEY = ?/cert/server-key.pem
```

SSL client:

```bash
ISQL_CONNECTION=SSL is -s localhost -port 20443 \
    -ssl_ca $ALTIBASE_HOME/cert/ca-cert.pem -ssl_verify \
    -u sys -p MANAGER
```

## 6. Validation

The steps below install both packages into a clean container and check the
server, the client and the absolute links. Minimal images may not include
`su` or the `openssl` command; install `util-linux` and `openssl` before the
server and SSL checks.

### 6.1 Rocky Linux (RPM)

Start the container from the source tree root:

```bash
docker run --rm -it \
    --name dbvm-rpm \
    -v <source>/target/packages/rpm/el9:/pkgs:ro \
    rockylinux:9.0
```

Inside the container, install both packages:

```bash
dnf install -y /pkgs/dbvm-server-*.rpm /pkgs/dbvm-client-*.rpm
```

Inspect the installed metadata and file lists:

```bash
rpm -qi dbvm-server
rpm -qi dbvm-client
rpm -ql dbvm-server
rpm -ql dbvm-client
```

For RED OS 8, use the RED OS image and the `rpm/red80` package directory:

```bash
docker run --rm -it \
    --name dbvm-redos \
    --entrypoint /bin/bash \
    -v <source>/target/packages/rpm/red80:/pkgs:ro \
    registry.red-soft.ru/ubi8/ubi:8.0.3-260922-amd64
```

Inside the container, the RPM install and inspection commands are the same as
for Rocky Linux 9.

### 6.2 Debian 12 (DEB)

Start the container from the source tree root:

```bash
docker run --rm -it \
    --name dbvm-deb \
    -v <source>/target/packages/deb/debian12:/pkgs:ro \
    debian:12.0
```

Inside the container:

```bash
apt-get update
apt-get install -y /pkgs/dbvm-server_*.deb /pkgs/dbvm-client_*.deb
```

Inspect the installed metadata and file lists:

```bash
dpkg -s dbvm-server
dpkg -s dbvm-client
dpkg -L dbvm-server
dpkg -L dbvm-client
```

For Ubuntu 24.04 LTS, use the Ubuntu image and the `deb/ubuntu24` package
directory:

```bash
docker run --rm -it \
    --name dbvm-ubuntu \
    --entrypoint /bin/bash \
    -v <source>/target/packages/deb/ubuntu24:/pkgs:ro \
    ubuntu:noble-20240423
```

Inside the container, the DEB install and inspection commands are the same as
for Debian 12.

For Astra Linux 1.8, use the Astra image and the `deb/astra1.8` package
directory:

```bash
docker run --rm -it \
    --name dbvm-astra \
    --entrypoint /bin/bash \
    -v <source>/target/packages/deb/astra1.8:/pkgs:ro \
    registry.astralinux.ru/astra/ubi18:1.8.1
```

Inside the container, the DEB install and inspection commands are the same as
for Debian 12.

### 6.3 Installed files and environment

Run inside either container. The login profile exports variables only for
members of the `dbvm` group, so run the environment checks as `dbvm`:

```bash
cat /etc/profile.d/dbvm.sh
cat /etc/profile.d/dbvm-client.sh
ls -l /etc/dbvm/7.3/server
ls -l /etc/dbvm/7.3/client

su - dbvm -c '
    source /etc/profile.d/dbvm.sh
    echo "$ALTIBASE_HOME"
    command -v isql
    command -v server
'

ls -l /usr/lib/dbvm/7.3/server
ls -l /usr/lib/dbvm/7.3/client
```

Check that the absolute links resolve:

```bash
for link in conf dbs xlogs arch_logs logs trc; do
    readlink -f "/usr/lib/dbvm/7.3/server/$link"
done

readlink -f /usr/lib/dbvm/7.3/client/conf
```

The expected targets:

```text
/etc/dbvm/7.3/server
/var/lib/dbvm/7.3/server/dbs
/var/lib/dbvm/7.3/server/xlogs
/var/lib/dbvm/7.3/server/arch_logs
/var/log/dbvm/7.3/server/logs
/var/log/dbvm/7.3/server/trc
/etc/dbvm/7.3/client
```

### 6.4 Server package check

Run as `dbvm`, create the database, start it and query it through the server
`isql`:

```bash
su - dbvm
source /etc/profile.d/dbvm.sh
cd "$ALTIBASE_HOME"

# server package: create and start the database
server create UTF8 UTF8
server start

printf 'select 1 from dual;\nexit;\n' > /tmp/query.sql

# server package: local sysdba check over the UNIX socket
isql -s 127.0.0.1 -u sys -p MANAGER -sysdba -f /tmp/query.sql

# server package: stop the database
server stop
exit
```

The same server steps as one command:

```bash
su - dbvm -c '
    source /etc/profile.d/dbvm.sh
    cd "$ALTIBASE_HOME"

    # server package: create and start the database
    server create UTF8 UTF8
    server start

    printf "select 1 from dual;\nexit;\n" > /tmp/query.sql

    # server package: local sysdba check over the UNIX socket
    isql -s 127.0.0.1 -u sys -p MANAGER -sysdba -f /tmp/query.sql

    # server package: stop the database
    server stop
'
```

### 6.5 Client package check

Start the database created in 6.4 and query it through the client package:

```bash
su - dbvm
source /etc/profile.d/dbvm-client.sh
cd "$ALTIBASE_HOME"

# server package: start the database created in 6.4
server start

printf 'select 1 from dual;\nexit;\n' > /tmp/query.sql

# client package: TCP check with the client home
ALTIBASE_HOME=/usr/lib/dbvm/7.3/client \
LD_LIBRARY_PATH=/usr/lib/dbvm/7.3/client/lib \
/usr/lib/dbvm/7.3/client/bin/isql \
    -s 127.0.0.1 -port 20300 -u sys -p MANAGER \
    -f /tmp/query.sql

# server package: stop the database
server stop
exit
```

The same client steps as one command:

```bash
su - dbvm -c '
    source /etc/profile.d/dbvm-client.sh
    cd "$ALTIBASE_HOME"

    # server package: start the database created in 6.4
    server start

    printf "select 1 from dual;\nexit;\n" > /tmp/query.sql

    # client package: TCP check with the client home
    ALTIBASE_HOME=/usr/lib/dbvm/7.3/client \
    LD_LIBRARY_PATH=/usr/lib/dbvm/7.3/client/lib \
    /usr/lib/dbvm/7.3/client/bin/isql \
        -s 127.0.0.1 -port 20300 -u sys -p MANAGER \
        -f /tmp/query.sql

    # server package: stop the database
    server stop
'
```

With the server package installed, the client profile sets the server home.
The client check overrides `ALTIBASE_HOME` and `LD_LIBRARY_PATH` for this
command to run the client `isql` over TCP. On a client-only host, the same
profile sets the client home instead.

For the SSL check, configure the server as described in section 5, start it,
connect with `is` over SSL and run the same query.

### 6.6 Automated validation

`pkg/native/validate.sh` installs the built packages in the target's clean
`test_image`, checks the package and DB Link files, then creates a database,
runs a sysdba query, a client TCP query and an SSL query.

```bash
./pkg/native/validate.sh --version 7.3.0 --release 1 --target redos8
./pkg/native/validate.sh --version 7.3.0 --release 1 --target astra1.8
./pkg/native/validate.sh --version 7.3.0 --release 1 --target ubuntu24
./pkg/native/validate.sh --version 7.3.0 --release 1 --group certified
```

The default test image is defined in `targets.sh`; override it for a single
target when testing another build of the same OS:

```bash
./pkg/native/validate.sh --version 7.3.0 --release 1 \
    --target redos8 \
    --test-image registry.red-soft.ru/ubi8/ubi:8.0.4-261215
```

The server TCP and SSL ports default to 20300 and 20443. Use `--port` and
`--ssl-port` to check another pair:

```bash
./pkg/native/validate.sh --version 7.3.0 --release 1 --target redos8 \
    --port 20301 --ssl-port 20444
```

The script handles RPM `tsflags=nodocs` and the Debian/Astra
`path-exclude /usr/share/doc/*` setting in the test container. A successful
run ends with:

```text
VALIDATION OK: target=<target> format=<rpm|deb>
```

## 7. Demo container

The demo container is built from the native packages and
`pkg/native/docker/demo-entrypoint.sh`. The entrypoint creates the database
on first start, optionally runs a SQL file, and keeps the server in the
foreground. It does not use systemd; the server runs as the `dbvm` user.

For compatibility with the reference demo image, the image also provides an
`altibase` account with the same UID and the `/home/altibase` layout:
`set_altibase.env`, `altibase_home` and `backup_dir`. The tutorial commands
that use `-u altibase` and source `/home/altibase/set_altibase.env` therefore
keep working. A headless JRE is installed, database links are enabled, and
AUTO_COMMIT is disabled as in the reference image.

The database is created inside the container under
`/var/lib/dbvm/<version>/server`. No volume is required. The data disappears
when the container is removed.

### 7.1 Building the image

Build the packages for the required target first:

```bash
./pkg/native/docker/docker_compile.sh --target ubuntu24
./release_packages.sh --version 7.3.0 --release 1 \
    --target ubuntu24 --skip-compile
```

The repository provides `pkg/native/docker/demo.Dockerfile`. It accepts
`BASE_IMAGE`, `PACKAGES_DIR` and `PACKAGE_FORMAT`.

For DEB, the defaults are Ubuntu 24.04 and `deb/ubuntu24`:

```bash
docker build -f pkg/native/docker/demo.Dockerfile \
    -t dbvm-demo:ubuntu24 .
```

The explicit form:

```bash
docker build -f pkg/native/docker/demo.Dockerfile \
    --build-arg BASE_IMAGE=ubuntu:noble-20240423 \
    --build-arg PACKAGES_DIR=target/packages/deb/ubuntu24 \
    --build-arg PACKAGE_FORMAT=deb \
    -t dbvm-demo:ubuntu24 .
```

For RPM:

```bash
docker build -f pkg/native/docker/demo.Dockerfile \
    --build-arg BASE_IMAGE=rockylinux:9.0 \
    --build-arg PACKAGES_DIR=target/packages/rpm/el9 \
    --build-arg PACKAGE_FORMAT=rpm \
    -t dbvm-demo:rocky9 .
```

`PACKAGES_DIR` is relative to the build context (`.`), not to the Dockerfile.
The Dockerfile copies `pkg/native/docker/demo-entrypoint.sh` into the image.
If the build context is not the source tree root, pass that root as the last
argument.

### 7.2 Running the container

`MODE=daemon` is the default:

```bash
docker run -d --name dbvm-demo \
    -p 20300:20300 \
    dbvm-demo:ubuntu24
```

Wait for startup:

```bash
docker logs -f dbvm-demo
```

The entrypoint prints:

```text
[dbvm-entrypoint] server is ready on port 20300
```

To run a SQL file after database creation:

```bash
docker run -d --name dbvm-demo \
    -p 20300:20300 \
    -v "$PWD/demo.sql:/demo/init.sql:ro" \
    -e FILE=/demo/init.sql \
    dbvm-demo:ubuntu24
```

`FILE` is executed on every `daemon` and `shell` start, so its SQL should be
idempotent. The entrypoint opens the file as root and passes it to `isql`
through standard input; the `dbvm` user does not need read permission on the
mounted file. If the entrypoint itself runs as `dbvm`, the file must be
readable by `dbvm`.

`MODE=isql` starts the server and opens an interactive `isql` session:

```bash
docker run --rm -it --name dbvm-demo-isql \
    -e MODE=isql \
    dbvm-demo:ubuntu24
```

The tutorial form uses the compatibility account:

```bash
docker run --rm -it --name dbvm-demo-isql \
    -u altibase \
    -e MODE=isql \
    dbvm-demo:ubuntu24
```

`MODE=shell` starts the server and opens a shell for `dbvm`:

```bash
docker run --rm -it --name dbvm-demo-shell \
    -e MODE=shell \
    dbvm-demo:ubuntu24
```

### 7.3 Environment variables

| Variable | Default | Description |
|---|---|---|
| `MODE` | `daemon` | `daemon`, `isql` or `shell` |
| `FILE` | empty | SQL file executed after database creation |
| `USER_ID` | `sys` | user for `FILE` and `isql` |
| `USER_PASSWD` | `manager` | password for `USER_ID` |
| `DB_SIZE` | `10` | initial database size in MB |
| `DB_CHARSET` | `UTF8` | database character set |
| `NATIONAL_CHARSET` | `UTF8` | national character set |
| `MASTER_REP_PORT` | empty | sets `REPLICATION_PORT_NO` before startup |
| `ALTIBASE_HOME` | `/home/altibase/altibase_home` | server home (symlink to the package tree) |

`DB_SIZE`, `DB_CHARSET` and `NATIONAL_CHARSET` are used only when the
database is created. If `USER_ID` is not `sys`, the entrypoint creates that
user after the initial database creation.

`MASTER_REP_PORT` is written to `REPLICATION_PORT_NO` in
`altibase.properties` before the database is created or started. The
replication tutorial uses this variable. The reference image's
`MODE=replication` is not ported; the tutorial uses `MODE=daemon` and creates
the replication manually.

### 7.4 Verification and cleanup

Check the server from inside the container:

```bash
docker exec dbvm-demo bash -c \
    "printf 'select 1 from dual;\nquit;\n' > /tmp/q.sql; chmod 644 /tmp/q.sql"

docker exec dbvm-demo su - dbvm -c \
    'isql -s 127.0.0.1 -port 20300 -u sys -p manager -silent -f /tmp/q.sql'
```

The tutorial-compatible form is:

```bash
docker exec dbvm-demo bash -lc \
    'source /home/altibase/set_altibase.env; isql -s 127.0.0.1 -port 20300 -u sys -p manager -silent -f /tmp/q.sql'
```

Expected result:

```text
1 row selected.
```

Stop and remove the container:

```bash
docker stop dbvm-demo
docker rm dbvm-demo
```

The demo entrypoint does not use a volume. Data is stored inside the
container and is lost on `docker rm`.

## 8. Known notes

- `3rdparty/SmartSSD/libsdm.so` is a PPC64 big-endian library. RPM builds use
  a strip wrapper that skips this file; DEB excludes it from `dpkg-shlibdeps`.
  The file is intentionally kept.

## 9. License

The build and packaging scripts, Dockerfiles and documentation in this
directory are licensed under AGPLv3. Installed maintainer scripts follow
the package license: AGPLv3 for the server package and LGPLv3 for the
client package.

## Appendix A. Installed permissions

Target installed state after package installation (specification).

| Mode | Applies to | Owner | Group | Others |
|---|---|---|---|---|
| `0750` | directories | `rwx` | `r-x` | `---` |
| `0750` | executable files | `rwx` | `r-x` | `---` |
| `0640` | regular files | `rw-` | `r--` | `---` |
| `0644` | regular files | `rw-` | `r--` | `r--` |
| `0755` | directories | `rwx` | `r-x` | `r-x` |
| `0777` | symlinks | `rwx` | `rwx` | `rwx` |

Symlink permissions are not used for access checks. `0777` is the nominal
mode shown by `ls -l` for a symlink, not a world-writable grant; access is
controlled by the mode of the target.

### A.1 Users and groups

| Account | Type | Created by | Used for |
|---|---|---|---|
| `dbvm` | regular user | server package | Runs the server; home `/home/dbvm`; shell `/bin/bash` |
| `dbvm` | group | server package; client package if absent | DBA group on server hosts; client-tool access group on client hosts |

### A.2 Server package

| Path | Owner:group | Mode | Type |
|---|---|---|---|
| `/usr/lib/dbvm` | `root:dbvm` | `0750` | directory |
| `/usr/lib/dbvm/7.3` | `root:dbvm` | `0750` | directory |
| `/etc/dbvm` | `root:dbvm` | `0750` | directory |
| `/etc/dbvm/7.3` | `root:dbvm` | `0750` | directory |
| `/usr/lib/dbvm/7.3/server` | `dbvm:dbvm` | `0750` | directory; contents are `root:dbvm` |
| `/usr/lib/dbvm/7.3/server/bin` | `root:dbvm` | `0750` | directory |
| `/usr/lib/dbvm/7.3/server/lib` | `root:dbvm` | directories `0750`, files `0640` | directories, files |
| `/etc/dbvm/7.3/server` | `dbvm:dbvm` | directories `0750`, files `0640` | directories, files |
| `/etc/dbvm/dbvm.env` | `root:root` | `0644` | file |
| `/etc/profile.d/dbvm.sh` | `root:root` | `0644` | file |
| `/usr/lib/systemd/system/dbvm.service` | `root:root` | `0644` | file |
| `/var/lib/dbvm` | `dbvm:dbvm` | `0750` | directory |
| `/var/lib/dbvm/7.3` | `dbvm:dbvm` | `0750` | directory |
| `/var/lib/dbvm/7.3/server` | `dbvm:dbvm` | `0750` | directory |
| `/var/lib/dbvm/7.3/server/dbs` | `dbvm:dbvm` | `0750` | directory |
| `/var/lib/dbvm/7.3/server/xlogs` | `dbvm:dbvm` | `0750` | directory |
| `/var/lib/dbvm/7.3/server/arch_logs` | `dbvm:dbvm` | `0750` | directory |
| `/var/log/dbvm` | `dbvm:dbvm` | `0750` | directory |
| `/var/log/dbvm/7.3` | `dbvm:dbvm` | `0750` | directory |
| `/var/log/dbvm/7.3/server` | `dbvm:dbvm` | `0750` | directory |
| `/var/log/dbvm/7.3/server/logs` | `dbvm:dbvm` | `0750` | directory |
| `/var/log/dbvm/7.3/server/trc` | `dbvm:dbvm` | `0750` | directory |
| `/usr/share/doc/dbvm-server` | `root:root` | directories `0755`, files `0644` | directories, files |
| `/usr/lib/dbvm/7.3/server/bin/altibase` | `root:dbvm` | `0750` | executable (setuid removed) |
| `/usr/lib/dbvm/7.3/server/conf` | `root:dbvm` | `0777` | symlink -> `/etc/dbvm/7.3/server` |
| `/usr/lib/dbvm/7.3/server/dbs` | `root:dbvm` | `0777` | symlink -> `/var/lib/dbvm/7.3/server/dbs` |
| `/usr/lib/dbvm/7.3/server/xlogs` | `root:dbvm` | `0777` | symlink -> `/var/lib/dbvm/7.3/server/xlogs` |
| `/usr/lib/dbvm/7.3/server/arch_logs` | `root:dbvm` | `0777` | symlink -> `/var/lib/dbvm/7.3/server/arch_logs` |
| `/usr/lib/dbvm/7.3/server/logs` | `root:dbvm` | `0777` | symlink -> `/var/log/dbvm/7.3/server/logs` |
| `/usr/lib/dbvm/7.3/server/trc` | `root:dbvm` | `0777` | symlink -> `/var/log/dbvm/7.3/server/trc` |

> **Why the server home is `dbvm:dbvm`.** The directory
> `/usr/lib/dbvm/7.3/server` itself is `dbvm:dbvm 0750`, while its
> contents are `root:dbvm`. Altibase `isql -sysdba` compares the caller
> UID with the owner of `$ALTIBASE_HOME`, and `server create`,
> `server start` and `server stop` run as `dbvm`. Without this ownership,
> sysdba operations fail with `ERR-9100B`. The directory owner is a
> runtime requirement; the `dbvm` group gets only read/execute access to
> the installed tree, not write access.
>
> `/etc/dbvm/7.3/server` is `dbvm:dbvm` because `isql` and `altipasswd`
> create and update `conf/syspassword` there. `altibase.properties` is
> read at startup; `ALTER USER` and `ALTER SYSTEM` do not rewrite it.

### A.3 Client package

| Path | Owner:group | Mode | Type |
|---|---|---|---|
| `/usr/lib/dbvm` | `root:dbvm` | `0750` | directory |
| `/usr/lib/dbvm/7.3` | `root:dbvm` | `0750` | directory |
| `/etc/dbvm` | `root:dbvm` | `0750` | directory |
| `/etc/dbvm/7.3` | `root:dbvm` | `0750` | directory |
| `/usr/lib/dbvm/7.3/client` | `root:dbvm` | directories `0750`, files `0640`, executables `0750` | directories, files, executables |
| `/usr/lib/dbvm/7.3/client/bin` | `root:dbvm` | `0750` | directory |
| `/usr/lib/dbvm/7.3/client/lib` | `root:dbvm` | directories `0750`, files `0640` | directories, files |
| `/etc/dbvm/7.3/client` | `root:dbvm` | directories `0750`, files `0640` | directories, files |
| `/etc/profile.d/dbvm-client.sh` | `root:root` | `0644` | file |
| `/usr/share/doc/dbvm-client` | `root:root` | directories `0755`, files `0644` | directories, files |
| `/usr/lib/dbvm/7.3/client/conf` | `root:dbvm` | `0777` | symlink -> `/etc/dbvm/7.3/client` |

### A.4 Access summary

| Principal | Server host | Client host |
|---|---|---|
| `root` | full access | full access |
| `dbvm` user | owns the server home directory, configuration and runtime data | not present |
| `dbvm` group | read/execute server tree | read/execute client tree |
| other users | no access | no access |

The profiles set `ALTIBASE_HOME`, `LD_LIBRARY_PATH` and `PATH` only for
members of the `dbvm` group. When both packages are installed on the same
host, the server home (`/usr/lib/dbvm/7.3/server`) takes precedence.

The server home directory itself is `dbvm:dbvm` because `isql -sysdba`
compares the caller UID with the owner of `$ALTIBASE_HOME`; the server is
started as `dbvm`. Binaries, libraries and data files inside the home are
`root:dbvm`; only the directory entry is owned by `dbvm`.

RPM applies the final ownership during unpack: `%pre` creates the `dbvm`
group and user, and `%files` uses `%attr(...)` for the server and client
trees. Therefore `rpm -V` does not report ownership or group drift.

DEB sets ownership in the maintainer scripts after unpacking. `debsums`
verifies content hashes only, and `dpkg-statoverride` pins individual paths
rather than a whole service tree. `dpkg` therefore has no `rpm -V`-equivalent
ownership check.

`/etc/dbvm/7.3/server` is writable by `dbvm` because the local sysdba
password file `conf/syspassword` is created and updated by `isql` and
`altipasswd`. `altibase.properties` is read at startup; `ALTER USER` and
`ALTER SYSTEM` do not rewrite it.

### A.5 Server manifest

Runtime database files are created by the server and are not listed.

```text
MODE OWNER:GROUP PATH
0750 root:dbvm /etc/dbvm
0750 root:dbvm /etc/dbvm/7.3
0750 dbvm:dbvm /etc/dbvm/7.3/server
0640 dbvm:dbvm /etc/dbvm/7.3/server/aexport.properties.sample
0640 dbvm:dbvm /etc/dbvm/7.3/server/altibase.properties
0640 dbvm:dbvm /etc/dbvm/7.3/server/altibase.properties.sample
0640 dbvm:dbvm /etc/dbvm/7.3/server/altibase.properties.shard
0640 dbvm:dbvm /etc/dbvm/7.3/server/altibase_cli.ini.sample
0640 dbvm:dbvm /etc/dbvm/7.3/server/dblink.conf
0640 dbvm:dbvm /etc/dbvm/7.3/server/dblink.conf.sample
0644 root:root /etc/dbvm/dbvm.env
0644 root:root /etc/profile.d/dbvm.sh
0750 root:dbvm /usr/lib/dbvm
0750 root:dbvm /usr/lib/dbvm/7.3
0750 dbvm:dbvm /usr/lib/dbvm/7.3/server
0750 root:dbvm /usr/lib/dbvm/7.3/server/3rdparty
0750 root:dbvm /usr/lib/dbvm/7.3/server/3rdparty/ArcGIS
0640 root:dbvm /usr/lib/dbvm/7.3/server/3rdparty/ArcGIS/spatial_ref_sys.sql
0750 root:dbvm /usr/lib/dbvm/7.3/server/3rdparty/SmartSSD
0640 root:dbvm /usr/lib/dbvm/7.3/server/3rdparty/SmartSSD/libsdm.so
0750 root:dbvm /usr/lib/dbvm/7.3/server/admin
0640 root:dbvm /usr/lib/dbvm/7.3/server/admin/adminview.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/admin/dumpReplScript.sql
0750 root:dbvm /usr/lib/dbvm/7.3/server/admin/install_proc.sh
0640 root:dbvm /usr/lib/dbvm/7.3/server/admin/showProcBody.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/admin/showProcedures.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/admin/showReplications.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/admin/showTables.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/admin/tracelog.sql
0750 root:dbvm /usr/lib/dbvm/7.3/server/altiComp
0640 root:dbvm /usr/lib/dbvm/7.3/server/altiComp/altiComp.cfg
0750 root:dbvm /usr/lib/dbvm/7.3/server/altiMon
0640 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/ReadMe.txt
0750 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/action_logs
0750 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/action_scripts
0750 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/action_scripts/cpu_act.sh
0640 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/action_scripts/cpu_act.sql
0750 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/action_scripts/db_usage.sh
0640 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/action_scripts/db_usage.sql
0750 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/action_scripts/logfile_act.sh
0640 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/action_scripts/logfile_act.sql
0750 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/action_scripts/long_query.sh
0640 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/action_scripts/long_query.sql
0750 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/action_scripts/mem_act.sh
0640 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/action_scripts/mem_act.sql
0750 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/action_scripts/mem_stat.sh
0640 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/action_scripts/mem_stat.sql
0750 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/action_scripts/rep_act.sh
0640 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/action_scripts/rep_act.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/altimon.jar
0750 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/conf
0640 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/conf/GroupMetrics.xml
0640 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/conf/Metrics.xml
0640 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/conf/config.xml
0640 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/conf/log4j.properties
0750 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/lib
0640 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/lib/com.altibase.picl.jar
0640 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/lib/commons-codec-1.6.jar
0640 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/lib/commons-collections-3.2.jar
0640 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/lib/commons-logging-1.1.jar
0640 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/lib/linux-x64.so
0640 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/lib/log4j.jar
0640 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/lib/quartz-all-1.6.6.jar
0640 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/lib/stax-1.2.0.jar
0640 root:dbvm /usr/lib/dbvm/7.3/server/altiMon/lib/stax-api-1.0.1.jar
0777 root:dbvm /usr/lib/dbvm/7.3/server/arch_logs -> /var/lib/dbvm/7.3/server/arch_logs
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/aexport
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/altiAudit
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/altiComp
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/altiProfile
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/altibase
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/altierr
0640 root:dbvm /usr/lib/dbvm/7.3/server/bin/altilinker.jar
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/altimon.sh
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/altipasswd
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/altiwrap
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/apre
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/awrite
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/checkServer
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/dumpbi
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/dumpci
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/dumpct
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/dumpdb
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/dumpddf
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/dumpla
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/dumplf
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/dumptbl
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/dumptrc
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/extprocAgent
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/il
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/iloader
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/iloaderup
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/is
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/isql
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/killCheckServer
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/lock-check
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/printkey
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/server
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/sesc
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/shardLoader
0750 root:dbvm /usr/lib/dbvm/7.3/server/bin/shmutil
0777 root:dbvm /usr/lib/dbvm/7.3/server/conf -> /etc/dbvm/7.3/server
0777 root:dbvm /usr/lib/dbvm/7.3/server/dbs -> /var/lib/dbvm/7.3/server/dbs
0750 root:dbvm /usr/lib/dbvm/7.3/server/global
0640 root:dbvm /usr/lib/dbvm/7.3/server/global/E_CM_US7ASCII.msg
0640 root:dbvm /usr/lib/dbvm/7.3/server/global/E_DK_US7ASCII.msg
0640 root:dbvm /usr/lib/dbvm/7.3/server/global/E_MM_US7ASCII.msg
0640 root:dbvm /usr/lib/dbvm/7.3/server/global/E_MT_US7ASCII.msg
0640 root:dbvm /usr/lib/dbvm/7.3/server/global/E_QP_US7ASCII.msg
0640 root:dbvm /usr/lib/dbvm/7.3/server/global/E_RP_US7ASCII.msg
0640 root:dbvm /usr/lib/dbvm/7.3/server/global/E_SD_US7ASCII.msg
0640 root:dbvm /usr/lib/dbvm/7.3/server/global/E_SM_US7ASCII.msg
0640 root:dbvm /usr/lib/dbvm/7.3/server/global/E_ST_US7ASCII.msg
0640 root:dbvm /usr/lib/dbvm/7.3/server/global/E_UL_US7ASCII.msg
0640 root:dbvm /usr/lib/dbvm/7.3/server/global/E_UT_US7ASCII.msg
0750 root:dbvm /usr/lib/dbvm/7.3/server/global/genErrMsg
0750 root:dbvm /usr/lib/dbvm/7.3/server/include
0640 root:dbvm /usr/lib/dbvm/7.3/server/include/acsAPI.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/include/acsTypes.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/include/alaAPI.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/include/alaTypes.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/include/altibaseMonitor.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/include/alticapi.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/include/aprePredefinedTypes.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/include/chksvr.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/include/iloaderApi.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/include/ses.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/include/sql.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/include/sqlcli.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/include/sqlext.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/include/sqltypes.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/include/sqlucode.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/include/stdNativeTypes.i
0640 root:dbvm /usr/lib/dbvm/7.3/server/include/stdWKBTypes.i
0640 root:dbvm /usr/lib/dbvm/7.3/server/include/ulpLibInterface.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/include/ulsAPI.i
0640 root:dbvm /usr/lib/dbvm/7.3/server/include/ulsPrimTypes.i
0640 root:dbvm /usr/lib/dbvm/7.3/server/include/xa.h
0750 root:dbvm /usr/lib/dbvm/7.3/server/lib
0640 root:dbvm /usr/lib/dbvm/7.3/server/lib/Altibase.jar
0640 root:dbvm /usr/lib/dbvm/7.3/server/lib/Altibase7_3.jar
0640 root:dbvm /usr/lib/dbvm/7.3/server/lib/Altibase_t.jar
0640 root:dbvm /usr/lib/dbvm/7.3/server/lib/libacs.a
0640 root:dbvm /usr/lib/dbvm/7.3/server/lib/libala.a
0750 root:dbvm /usr/lib/dbvm/7.3/server/lib/libala_sl.so
0640 root:dbvm /usr/lib/dbvm/7.3/server/lib/libaltibaseMonitor.a
0750 root:dbvm /usr/lib/dbvm/7.3/server/lib/libaltibaseMonitor_sl.so
0750 root:dbvm /usr/lib/dbvm/7.3/server/lib/libaltibase_odbc-64bit-ul32.so
0750 root:dbvm /usr/lib/dbvm/7.3/server/lib/libaltibase_odbc-64bit-ul64.so
0640 root:dbvm /usr/lib/dbvm/7.3/server/lib/libalticapi.a
0750 root:dbvm /usr/lib/dbvm/7.3/server/lib/libalticapi_sl.so
0750 root:dbvm /usr/lib/dbvm/7.3/server/lib/libalticore.so
0750 root:dbvm /usr/lib/dbvm/7.3/server/lib/libaltijext.so
0640 root:dbvm /usr/lib/dbvm/7.3/server/lib/libaltiutil.a
0750 root:dbvm /usr/lib/dbvm/7.3/server/lib/libaltiutil_sl.so
0640 root:dbvm /usr/lib/dbvm/7.3/server/lib/libapre.a
0750 root:dbvm /usr/lib/dbvm/7.3/server/lib/libapre_sl.so
0640 root:dbvm /usr/lib/dbvm/7.3/server/lib/libchksvr.a
0750 root:dbvm /usr/lib/dbvm/7.3/server/lib/libchksvr_sl.so
0640 root:dbvm /usr/lib/dbvm/7.3/server/lib/libiloader.a
0750 root:dbvm /usr/lib/dbvm/7.3/server/lib/libiloader_sl.so
0640 root:dbvm /usr/lib/dbvm/7.3/server/lib/libodbccli.a
0750 root:dbvm /usr/lib/dbvm/7.3/server/lib/libodbccli_sl.so
0640 root:dbvm /usr/lib/dbvm/7.3/server/lib/libsesc.a
0750 root:dbvm /usr/lib/dbvm/7.3/server/lib/libsesc_sl.so
0640 root:dbvm /usr/lib/dbvm/7.3/server/lib/libshardcli.a
0750 root:dbvm /usr/lib/dbvm/7.3/server/lib/libshardcli_sl.so
0777 root:dbvm /usr/lib/dbvm/7.3/server/logs -> /var/log/dbvm/7.3/server/logs
0750 root:dbvm /usr/lib/dbvm/7.3/server/msg
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/APRE.ban
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/DUMPCI.ban
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/DUMPDDF.ban
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/DUMPLA.ban
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/DUMPLF.ban
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/E_CM_KO16KSC5601.msb
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/E_CM_US7ASCII.msb
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/E_DK_KO16KSC5601.msb
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/E_DK_US7ASCII.msb
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/E_ID_KO16KSC5601.msb
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/E_ID_US7ASCII.msb
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/E_MM_KO16KSC5601.msb
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/E_MM_US7ASCII.msb
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/E_MT_KO16KSC5601.msb
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/E_MT_US7ASCII.msb
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/E_QP_KO16KSC5601.msb
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/E_QP_US7ASCII.msb
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/E_RP_KO16KSC5601.msb
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/E_RP_US7ASCII.msb
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/E_SD_KO16KSC5601.msb
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/E_SD_US7ASCII.msb
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/E_SM_KO16KSC5601.msb
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/E_SM_US7ASCII.msb
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/E_ST_KO16KSC5601.msb
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/E_ST_US7ASCII.msb
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/ILOADER.ban
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/ISQL.ban
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/SHARDLOADER.ban
0640 root:dbvm /usr/lib/dbvm/7.3/server/msg/manual.txt
0750 root:dbvm /usr/lib/dbvm/7.3/server/packages
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/catproc.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_alert.plb
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_alert.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_application_info.plb
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_application_info.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_concurrent_exec.plb
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_concurrent_exec.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_lock.plb
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_lock.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_metadata.plb
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_metadata.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_output.plb
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_output.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_random.plb
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_random.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_recyclebin.plb
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_recyclebin.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_shard.plb
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_shard.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_shard_get_diagnostics.plb
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_shard_get_diagnostics.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_sql.plb
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_sql.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_sql_plan_cache.plb
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_sql_plan_cache.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_standard.plb
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_standard.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_stats.plb
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_stats.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_utility.plb
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/dbms_utility.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/standard.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/sys_context.plb
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/sys_context.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/sys_spatial.plb
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/sys_spatial.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/utl_copyswap.plb
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/utl_copyswap.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/utl_file.plb
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/utl_file.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/utl_raw.plb
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/utl_raw.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/utl_shard_online_rebuild.plb
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/utl_shard_online_rebuild.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/utl_smtp.plb
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/utl_smtp.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/utl_tcp.plb
0640 root:dbvm /usr/lib/dbvm/7.3/server/packages/utl_tcp.sql
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/ALA
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/ALA/Altibase
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ALA/Altibase/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ALA/Altibase/ReplToAltiSample.c
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/ALA/Oracle
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ALA/Oracle/ReplToOraSample.c
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/ALA/OracleOCI
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ALA/OracleOCI/AlaReceiver.c
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ALA/OracleOCI/AlaReceiver.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ALA/OracleOCI/AlaToOciConfig.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ALA/OracleOCI/DBLog.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ALA/OracleOCI/Exception.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ALA/OracleOCI/Main.c
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ALA/OracleOCI/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ALA/OracleOCI/OciApplier.c
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ALA/OracleOCI/OciApplier.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ALA/OracleOCI/README
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/BLOB
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/BLOB/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/BLOB/MemoryDBMS.txt
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/BLOB/blobSample.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/BLOB/schema.sql
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/CLOB
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/CLOB/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/CLOB/MemoryDBMS.txt
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/CLOB/clobSample.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/CLOB/schema.sql
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/Fail-Over
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/Fail-Over/FailOverSample.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/Fail-Over/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/Makefile_cparse
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/SSL
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/SSL/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/SSL/schema.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/SSL/sslSample.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/anon.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/argument.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/arrays1.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/arrays2.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/binary.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/connect1.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/connect2.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/cparsefull.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/cursor1.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/cursor2.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/date.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/declare_stmt.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/delete.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/diagnostics.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/dynamic1.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/dynamic2.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/dynamic3.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/dynamic4.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/free.sc
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/include
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/include/hostvar.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/include/hostvar2.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/indicator.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/insert.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/macro.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/mc1.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/mc2.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/mc3.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/mt1.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/mt2.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/numeric.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/pointer.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/psm1.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/psm2.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/psm3.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/psm4.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/runtime_error_check.sc
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/schema
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/schema/schema.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/select.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/update.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/varchar.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/whenever1.sc
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/APRE/whenever2.sc
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/Fail-Over
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/Fail-Over/FailOverCallbackSample.c
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/Fail-Over/FailOverSample.c
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/Fail-Over/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/README
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/SSL
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/SSL/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/SSL/common.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/SSL/schema.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/SSL/sslSample.c
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/common.h
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_blob.c
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_blob.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_clob.c
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_clob.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_ex1.c
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_ex1.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_ex2.c
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_ex2.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_ex3.c
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_ex3.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_ex4.c
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_ex4.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_ex5.c
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_ex5.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_ex6.c
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_ex6.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_ex7.c
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_ex7.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_meta1.c
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_meta2.c
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_meta2.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_meta8.c
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_meta8.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_mt.c
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_tran1.c
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_tran1.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_tran2.c
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_tran2.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CAPI/demo_tran2_sel.sql
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/CHECKSERVER
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CHECKSERVER/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CHECKSERVER/checkServer.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/CHECKSERVER/checkServerCancel.cpp
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/ILOADERAPI
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ILOADERAPI/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ILOADERAPI/create.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ILOADERAPI/create_mt.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ILOADERAPI/datain.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ILOADERAPI/datain_cb.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ILOADERAPI/datain_cb_1.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ILOADERAPI/datain_cb_2.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ILOADERAPI/datain_mt.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ILOADERAPI/dataout.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ILOADERAPI/dataout_cb.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ILOADERAPI/dataout_cb_1.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ILOADERAPI/dataout_cb_2.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ILOADERAPI/dataout_mt.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ILOADERAPI/formout.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ILOADERAPI/formout_mt.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ILOADERAPI/insert.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/ILOADERAPI/insert_mt.sql
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/BLOB
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/BLOB/TestBLOB.java
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/BLOB/adccenter.gif
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/BLOB/altibase.gif
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/BLOB/schema.sql
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/CLOB
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/CLOB/Greetings.txt
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/CLOB/MemoryDBMS.txt
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/CLOB/TestCLOB.java
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/CLOB/schema.sql
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/Fail-Over
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/Fail-Over/FailOverCallbackSample.java
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/Fail-Over/FailOverSampleSTF.java
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/Fail-Over/MyFailOverCallback.java
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/Logging
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/Logging/SimpleSQL.java
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/Logging/drop_schema.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/Logging/logging.properties
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/Logging/run.sh
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/MultipleResultSet
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/MultipleResultSet/MultipleResultSet.java
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/MultipleResultSet/schema.sql
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/SSL
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/SSL/SslSimpleSQL.java
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/SimpleSQL
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/JDBC/SimpleSQL/SimpleSQL.java
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/SHARD
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/SHARD/Fail-Over
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SHARD/Fail-Over/FailoverSample.java
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SHARD/Fail-Over/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SHARD/Fail-Over/failoversample.cpp
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoJDBC
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoJDBC/WKB
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoJDBC/WKB/DeleteWKB.java
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoJDBC/WKB/InsertWKB.java
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoJDBC/WKB/SelectWKB.java
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoJDBC/WKB/UpdateWKB.java
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoJDBC/WKB/schema.sql
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoJDBC/WKT
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoJDBC/WKT/DeleteWKT.java
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoJDBC/WKT/InsertWKT.java
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoJDBC/WKT/SelectWKT.java
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoJDBC/WKT/UpdateWKT.java
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoJDBC/WKT/schema.sql
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoODBC
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoODBC/WKB
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoODBC/WKB/MakeDelete.mk
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoODBC/WKB/MakeInsert.mk
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoODBC/WKB/MakeSelect.mk
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoODBC/WKB/MakeUpdate.mk
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoODBC/WKB/deleteWKB.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoODBC/WKB/insertWKB.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoODBC/WKB/schema.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoODBC/WKB/selectWKB.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoODBC/WKB/updateWKB.cpp
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoODBC/WKT
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoODBC/WKT/MakeDelete.mk
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoODBC/WKT/MakeInsert.mk
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoODBC/WKT/MakeSelect.mk
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoODBC/WKT/MakeUpdate.mk
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoODBC/WKT/deleteWKT.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoODBC/WKT/insertWKT.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoODBC/WKT/schema.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoODBC/WKT/selectWKT.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/GeoODBC/WKT/updateWKT.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/deleteObject.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/deleteObject.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/insertObject.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/insertObject.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/selectObject.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/selectObject.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/updateObject.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SPATIAL/updateObject.sql
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/BLOB
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/BLOB/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/BLOB/MemoryDBMS.txt
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/BLOB/blobSample.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/BLOB/schema.sql
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/CLOB
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/CLOB/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/CLOB/MemoryDBMS.txt
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/CLOB/clobSample.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/CLOB/schema.sql
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/Fail-Over
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/Fail-Over/DistributedOLTPSample_ULFailOver.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/Fail-Over/FailOverCallbackSample.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/Fail-Over/FailOverSample.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/Fail-Over/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/README
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/SSL
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/SSL/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/SSL/schema.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/SSL/sslSample.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_cpool.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_dead.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_ex1.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_ex1.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_ex2.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_ex2.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_ex3.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_ex3.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_ex4.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_ex4.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_ex5.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_ex5.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_ex6.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_ex6.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_ex7.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_ex7.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_ex8.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_ex8.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_info1.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_info2.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_info2.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_message.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_message.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_meta1.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_meta10.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_meta10.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_meta2.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_meta2.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_meta3.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_meta3.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_meta4.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_meta4.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_meta5.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_meta5.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_meta6.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_meta6.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_meta7.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_meta7.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_meta8.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_meta8.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_meta9.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_meta9.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_mt.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_plan.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_plan.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_tran1.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_tran1.sql
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_tran2.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/SQLCLI/demo_tran2.sql
0750 root:dbvm /usr/lib/dbvm/7.3/server/sample/UTIL
0640 root:dbvm /usr/lib/dbvm/7.3/server/sample/UTIL/altiGrep.java
0777 root:dbvm /usr/lib/dbvm/7.3/server/trc -> /var/log/dbvm/7.3/server/trc
0777 root:dbvm /usr/lib/dbvm/7.3/server/xlogs -> /var/lib/dbvm/7.3/server/xlogs
0644 root:root /usr/lib/systemd/system/dbvm.service
0755 root:root /usr/share/doc/dbvm-server
0644 root:root /usr/share/doc/dbvm-server/COPYING.GNU-AGPLv3
0644 root:root /usr/share/doc/dbvm-server/COPYING.readme
0644 root:root /usr/share/doc/dbvm-server/VERSION
0750 dbvm:dbvm /var/lib/dbvm
0750 dbvm:dbvm /var/lib/dbvm/7.3
0750 dbvm:dbvm /var/lib/dbvm/7.3/server
0750 dbvm:dbvm /var/lib/dbvm/7.3/server/arch_logs
0750 dbvm:dbvm /var/lib/dbvm/7.3/server/dbs
0750 dbvm:dbvm /var/lib/dbvm/7.3/server/xlogs
0750 dbvm:dbvm /var/log/dbvm
0750 dbvm:dbvm /var/log/dbvm/7.3
0750 dbvm:dbvm /var/log/dbvm/7.3/server
0750 dbvm:dbvm /var/log/dbvm/7.3/server/logs
0750 dbvm:dbvm /var/log/dbvm/7.3/server/trc
```

### A.6 Client manifest

```text
MODE OWNER:GROUP PATH
0750 root:dbvm /etc/dbvm
0750 root:dbvm /etc/dbvm/7.3
0750 root:dbvm /etc/dbvm/7.3/client
0640 root:dbvm /etc/dbvm/7.3/client/aexport.properties.sample
0640 root:dbvm /etc/dbvm/7.3/client/altibase.properties
0640 root:dbvm /etc/dbvm/7.3/client/altibase.properties.sample
0640 root:dbvm /etc/dbvm/7.3/client/altibase_cli.ini.sample
0644 root:root /etc/profile.d/dbvm-client.sh
0750 root:dbvm /usr/lib/dbvm
0750 root:dbvm /usr/lib/dbvm/7.3
0750 root:dbvm /usr/lib/dbvm/7.3/client
0750 root:dbvm /usr/lib/dbvm/7.3/client/3rdparty
0750 root:dbvm /usr/lib/dbvm/7.3/client/admin
0640 root:dbvm /usr/lib/dbvm/7.3/client/admin/adminview.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/admin/dumpReplScript.sql
0750 root:dbvm /usr/lib/dbvm/7.3/client/admin/install_proc.sh
0640 root:dbvm /usr/lib/dbvm/7.3/client/admin/showProcBody.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/admin/showProcedures.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/admin/showReplications.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/admin/showTables.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/admin/tracelog.sql
0750 root:dbvm /usr/lib/dbvm/7.3/client/altiComp
0640 root:dbvm /usr/lib/dbvm/7.3/client/altiComp/altiComp.cfg
0750 root:dbvm /usr/lib/dbvm/7.3/client/bin
0750 root:dbvm /usr/lib/dbvm/7.3/client/bin/aexport
0750 root:dbvm /usr/lib/dbvm/7.3/client/bin/altiComp
0750 root:dbvm /usr/lib/dbvm/7.3/client/bin/altierr
0750 root:dbvm /usr/lib/dbvm/7.3/client/bin/altiwrap
0750 root:dbvm /usr/lib/dbvm/7.3/client/bin/apre
0750 root:dbvm /usr/lib/dbvm/7.3/client/bin/il
0750 root:dbvm /usr/lib/dbvm/7.3/client/bin/iloader
0750 root:dbvm /usr/lib/dbvm/7.3/client/bin/iloaderup
0750 root:dbvm /usr/lib/dbvm/7.3/client/bin/is
0750 root:dbvm /usr/lib/dbvm/7.3/client/bin/isql
0750 root:dbvm /usr/lib/dbvm/7.3/client/bin/sesc
0750 root:dbvm /usr/lib/dbvm/7.3/client/bin/shardLoader
0777 root:dbvm /usr/lib/dbvm/7.3/client/conf -> /etc/dbvm/7.3/client
0750 root:dbvm /usr/lib/dbvm/7.3/client/include
0640 root:dbvm /usr/lib/dbvm/7.3/client/include/acsAPI.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/include/acsTypes.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/include/alaAPI.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/include/alaTypes.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/include/altibaseMonitor.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/include/alticapi.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/include/aprePredefinedTypes.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/include/iloaderApi.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/include/ses.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/include/sql.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/include/sqlcli.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/include/sqlext.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/include/sqltypes.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/include/sqlucode.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/include/stdNativeTypes.i
0640 root:dbvm /usr/lib/dbvm/7.3/client/include/stdWKBTypes.i
0640 root:dbvm /usr/lib/dbvm/7.3/client/include/ulpLibInterface.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/include/ulsAPI.i
0640 root:dbvm /usr/lib/dbvm/7.3/client/include/ulsPrimTypes.i
0640 root:dbvm /usr/lib/dbvm/7.3/client/include/xa.h
0750 root:dbvm /usr/lib/dbvm/7.3/client/lib
0640 root:dbvm /usr/lib/dbvm/7.3/client/lib/libacs.a
0640 root:dbvm /usr/lib/dbvm/7.3/client/lib/libala.a
0750 root:dbvm /usr/lib/dbvm/7.3/client/lib/libala_sl.so
0640 root:dbvm /usr/lib/dbvm/7.3/client/lib/libaltibaseMonitor.a
0750 root:dbvm /usr/lib/dbvm/7.3/client/lib/libaltibaseMonitor_sl.so
0750 root:dbvm /usr/lib/dbvm/7.3/client/lib/libaltibase_odbc-64bit-ul32.so
0750 root:dbvm /usr/lib/dbvm/7.3/client/lib/libaltibase_odbc-64bit-ul64.so
0640 root:dbvm /usr/lib/dbvm/7.3/client/lib/libalticapi.a
0750 root:dbvm /usr/lib/dbvm/7.3/client/lib/libalticapi_sl.so
0750 root:dbvm /usr/lib/dbvm/7.3/client/lib/libaltijext.so
0640 root:dbvm /usr/lib/dbvm/7.3/client/lib/libaltiutil.a
0750 root:dbvm /usr/lib/dbvm/7.3/client/lib/libaltiutil_sl.so
0640 root:dbvm /usr/lib/dbvm/7.3/client/lib/libapre.a
0750 root:dbvm /usr/lib/dbvm/7.3/client/lib/libapre_sl.so
0640 root:dbvm /usr/lib/dbvm/7.3/client/lib/libiloader.a
0750 root:dbvm /usr/lib/dbvm/7.3/client/lib/libiloader_sl.so
0640 root:dbvm /usr/lib/dbvm/7.3/client/lib/libodbccli.a
0750 root:dbvm /usr/lib/dbvm/7.3/client/lib/libodbccli_sl.so
0640 root:dbvm /usr/lib/dbvm/7.3/client/lib/libsesc.a
0750 root:dbvm /usr/lib/dbvm/7.3/client/lib/libsesc_sl.so
0640 root:dbvm /usr/lib/dbvm/7.3/client/lib/libshardcli.a
0750 root:dbvm /usr/lib/dbvm/7.3/client/lib/libshardcli_sl.so
0750 root:dbvm /usr/lib/dbvm/7.3/client/msg
0640 root:dbvm /usr/lib/dbvm/7.3/client/msg/APRE.ban
0640 root:dbvm /usr/lib/dbvm/7.3/client/msg/ILOADER.ban
0640 root:dbvm /usr/lib/dbvm/7.3/client/msg/ISQL.ban
0640 root:dbvm /usr/lib/dbvm/7.3/client/msg/SHARDLOADER.ban
0640 root:dbvm /usr/lib/dbvm/7.3/client/msg/manual.txt
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/ALA
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/ALA/Altibase
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ALA/Altibase/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ALA/Altibase/ReplToAltiSample.c
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/ALA/Oracle
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ALA/Oracle/ReplToOraSample.c
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/ALA/OracleOCI
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ALA/OracleOCI/AlaReceiver.c
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ALA/OracleOCI/AlaReceiver.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ALA/OracleOCI/AlaToOciConfig.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ALA/OracleOCI/DBLog.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ALA/OracleOCI/Exception.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ALA/OracleOCI/Main.c
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ALA/OracleOCI/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ALA/OracleOCI/OciApplier.c
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ALA/OracleOCI/OciApplier.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ALA/OracleOCI/README
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/BLOB
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/BLOB/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/BLOB/MemoryDBMS.txt
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/BLOB/blobSample.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/BLOB/schema.sql
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/CLOB
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/CLOB/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/CLOB/MemoryDBMS.txt
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/CLOB/clobSample.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/CLOB/schema.sql
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/Fail-Over
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/Fail-Over/FailOverSample.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/Fail-Over/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/Makefile_cparse
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/SSL
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/SSL/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/SSL/schema.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/SSL/sslSample.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/anon.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/argument.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/arrays1.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/arrays2.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/binary.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/connect1.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/connect2.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/cparsefull.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/cursor1.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/cursor2.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/date.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/declare_stmt.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/delete.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/diagnostics.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/dynamic1.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/dynamic2.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/dynamic3.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/dynamic4.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/free.sc
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/include
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/include/hostvar.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/include/hostvar2.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/indicator.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/insert.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/macro.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/mc1.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/mc2.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/mc3.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/mt1.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/mt2.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/numeric.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/pointer.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/psm1.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/psm2.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/psm3.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/psm4.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/runtime_error_check.sc
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/schema
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/schema/schema.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/select.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/update.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/varchar.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/whenever1.sc
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/APRE/whenever2.sc
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/Fail-Over
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/Fail-Over/FailOverCallbackSample.c
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/Fail-Over/FailOverSample.c
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/Fail-Over/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/README
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/SSL
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/SSL/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/SSL/common.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/SSL/schema.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/SSL/sslSample.c
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/common.h
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_blob.c
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_blob.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_clob.c
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_clob.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_ex1.c
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_ex1.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_ex2.c
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_ex2.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_ex3.c
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_ex3.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_ex4.c
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_ex4.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_ex5.c
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_ex5.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_ex6.c
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_ex6.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_ex7.c
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_ex7.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_meta1.c
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_meta2.c
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_meta2.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_meta8.c
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_meta8.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_mt.c
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_tran1.c
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_tran1.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_tran2.c
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_tran2.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/CAPI/demo_tran2_sel.sql
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/ILOADERAPI
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ILOADERAPI/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ILOADERAPI/create.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ILOADERAPI/create_mt.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ILOADERAPI/datain.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ILOADERAPI/datain_cb.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ILOADERAPI/datain_cb_1.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ILOADERAPI/datain_cb_2.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ILOADERAPI/datain_mt.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ILOADERAPI/dataout.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ILOADERAPI/dataout_cb.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ILOADERAPI/dataout_cb_1.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ILOADERAPI/dataout_cb_2.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ILOADERAPI/dataout_mt.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ILOADERAPI/formout.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ILOADERAPI/formout_mt.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ILOADERAPI/insert.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/ILOADERAPI/insert_mt.sql
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/BLOB
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/BLOB/TestBLOB.java
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/BLOB/adccenter.gif
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/BLOB/altibase.gif
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/BLOB/schema.sql
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/CLOB
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/CLOB/Greetings.txt
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/CLOB/MemoryDBMS.txt
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/CLOB/TestCLOB.java
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/CLOB/schema.sql
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/Fail-Over
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/Fail-Over/FailOverCallbackSample.java
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/Fail-Over/FailOverSampleSTF.java
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/Fail-Over/MyFailOverCallback.java
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/Logging
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/Logging/SimpleSQL.java
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/Logging/drop_schema.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/Logging/logging.properties
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/Logging/run.sh
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/MultipleResultSet
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/MultipleResultSet/MultipleResultSet.java
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/MultipleResultSet/schema.sql
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/SSL
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/SSL/SslSimpleSQL.java
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/SimpleSQL
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/JDBC/SimpleSQL/SimpleSQL.java
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/SHARD
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/SHARD/Fail-Over
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SHARD/Fail-Over/FailoverSample.java
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SHARD/Fail-Over/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SHARD/Fail-Over/failoversample.cpp
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoJDBC
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoJDBC/WKB
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoJDBC/WKB/DeleteWKB.java
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoJDBC/WKB/InsertWKB.java
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoJDBC/WKB/SelectWKB.java
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoJDBC/WKB/UpdateWKB.java
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoJDBC/WKB/schema.sql
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoJDBC/WKT
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoJDBC/WKT/DeleteWKT.java
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoJDBC/WKT/InsertWKT.java
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoJDBC/WKT/SelectWKT.java
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoJDBC/WKT/UpdateWKT.java
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoJDBC/WKT/schema.sql
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoODBC
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoODBC/WKB
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoODBC/WKB/MakeDelete.mk
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoODBC/WKB/MakeInsert.mk
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoODBC/WKB/MakeSelect.mk
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoODBC/WKB/MakeUpdate.mk
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoODBC/WKB/deleteWKB.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoODBC/WKB/insertWKB.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoODBC/WKB/schema.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoODBC/WKB/selectWKB.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoODBC/WKB/updateWKB.cpp
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoODBC/WKT
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoODBC/WKT/MakeDelete.mk
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoODBC/WKT/MakeInsert.mk
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoODBC/WKT/MakeSelect.mk
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoODBC/WKT/MakeUpdate.mk
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoODBC/WKT/deleteWKT.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoODBC/WKT/insertWKT.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoODBC/WKT/schema.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoODBC/WKT/selectWKT.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/GeoODBC/WKT/updateWKT.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/deleteObject.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/deleteObject.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/insertObject.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/insertObject.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/selectObject.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/selectObject.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/updateObject.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SPATIAL/updateObject.sql
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/BLOB
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/BLOB/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/BLOB/MemoryDBMS.txt
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/BLOB/blobSample.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/BLOB/schema.sql
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/CLOB
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/CLOB/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/CLOB/MemoryDBMS.txt
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/CLOB/clobSample.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/CLOB/schema.sql
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/Fail-Over
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/Fail-Over/DistributedOLTPSample_ULFailOver.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/Fail-Over/FailOverCallbackSample.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/Fail-Over/FailOverSample.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/Fail-Over/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/README
0750 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/SSL
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/SSL/Makefile
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/SSL/schema.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/SSL/sslSample.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_cpool.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_dead.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_ex1.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_ex1.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_ex2.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_ex2.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_ex3.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_ex3.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_ex4.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_ex4.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_ex5.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_ex5.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_ex6.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_ex6.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_ex7.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_ex7.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_ex8.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_ex8.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_info1.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_info2.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_info2.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_message.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_message.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_meta1.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_meta10.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_meta10.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_meta2.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_meta2.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_meta3.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_meta3.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_meta4.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_meta4.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_meta5.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_meta5.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_meta6.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_meta6.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_meta7.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_meta7.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_meta8.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_meta8.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_meta9.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_meta9.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_mt.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_plan.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_plan.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_tran1.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_tran1.sql
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_tran2.cpp
0640 root:dbvm /usr/lib/dbvm/7.3/client/sample/SQLCLI/demo_tran2.sql
0755 root:root /usr/share/doc/dbvm-client
0644 root:root /usr/share/doc/dbvm-client/COPYING.GNU-LGPLv3
0644 root:root /usr/share/doc/dbvm-client/COPYING.readme
0644 root:root /usr/share/doc/dbvm-client/VERSION
```
