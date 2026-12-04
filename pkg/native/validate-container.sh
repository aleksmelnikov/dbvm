#!/bin/bash

# Copyright (c) 2026 DBVM (dbvm.com)
# SPDX-License-Identifier: AGPL-3.0-or-later

# In-container installation checks. This script is started by validate.sh
# inside a clean test image; it must not depend on the DBVM build tree.
#
# Direct debugging run, from the repository root:
#   docker run --rm -it \
#       -v "$PWD/target/packages/rpm/redos8:/pkgs:ro" \
#       -v "$PWD/pkg/native/validate-container.sh:/validate-container.sh:ro" \
#       --entrypoint /bin/bash \
#       registry.red-soft.ru/ubi8/ubi:8.0.3-261201 \
#       /validate-container.sh --target redos8 --format rpm \
#           --version 7.3.0 --release 1

set -euo pipefail

#===============================================================================
#  Configuration
#===============================================================================

FORMAT=
TARGET=
VERSION=
RELEASE=
PORT=20300
SSL_PORT=20443

while [ "$#" -gt 0 ]; do
    case "$1" in
        --format)
            [ "$#" -ge 2 ] || { echo "validate-container: --format requires an argument" >&2; exit 1; }
            FORMAT=$2
            shift 2
            ;;
        --target)
            [ "$#" -ge 2 ] || { echo "validate-container: --target requires an argument" >&2; exit 1; }
            TARGET=$2
            shift 2
            ;;
        --version)
            [ "$#" -ge 2 ] || { echo "validate-container: --version requires an argument" >&2; exit 1; }
            VERSION=$2
            shift 2
            ;;
        --release)
            [ "$#" -ge 2 ] || { echo "validate-container: --release requires an argument" >&2; exit 1; }
            RELEASE=$2
            shift 2
            ;;
        --port)
            [ "$#" -ge 2 ] || { echo "validate-container: --port requires an argument" >&2; exit 1; }
            PORT=$2
            shift 2
            ;;
        --ssl-port)
            [ "$#" -ge 2 ] || { echo "validate-container: --ssl-port requires an argument" >&2; exit 1; }
            SSL_PORT=$2
            shift 2
            ;;
        *)
            echo "validate-container: unknown argument: $1" >&2
            exit 1
            ;;
    esac
done

[ -n "$TARGET" ] || { echo "validate-container: --target is required" >&2; exit 1; }
[ -n "$VERSION" ] || { echo "validate-container: --version is required" >&2; exit 1; }
[ -n "$RELEASE" ] || { echo "validate-container: --release is required" >&2; exit 1; }
case "$PORT" in
    ''|*[!0-9]*) { echo "validate-container: invalid TCP port: $PORT" >&2; exit 1; } ;;
esac
case "$SSL_PORT" in
    ''|*[!0-9]*) { echo "validate-container: invalid SSL port: $SSL_PORT" >&2; exit 1; } ;;
esac
[ "$PORT" -ge 1 ] && [ "$PORT" -le 65535 ] || { echo "validate-container: invalid TCP port: $PORT" >&2; exit 1; }
[ "$SSL_PORT" -ge 1 ] && [ "$SSL_PORT" -le 65535 ] || { echo "validate-container: invalid SSL port: $SSL_PORT" >&2; exit 1; }
case "$FORMAT" in
    rpm|deb) ;;
    *) echo "validate-container: unsupported format: $FORMAT" >&2; exit 1 ;;
esac

SERIES=${VERSION%.*}

#===============================================================================
#  Helpers
#===============================================================================

fail() {
    echo "VALIDATION FAILED: $*" >&2
    exit 1
}

step() {
    echo "==> $*"
}

run_checked() {
    local label=$1
    shift
    local output
    if ! output=$("$@" 2>&1); then
        printf '%s\n' "$output" >&2
        fail "$label"
    fi
}

dbvm_create() {
    su -s /bin/bash - dbvm <<'EOF'
set -e
source /etc/profile.d/dbvm.sh
cd "$ALTIBASE_HOME"
server create UTF8 UTF8
EOF
}

dbvm_start() {
    su -s /bin/bash - dbvm <<'EOF'
set -e
source /etc/profile.d/dbvm.sh
cd "$ALTIBASE_HOME"
server start
EOF
}

dbvm_stop() {
    su -s /bin/bash - dbvm <<'EOF'
set -e
source /etc/profile.d/dbvm.sh
cd "$ALTIBASE_HOME"
server stop
EOF
}

dbvm_sysdba_query() {
    su -s /bin/bash - dbvm <<'EOF'
set -e
source /etc/profile.d/dbvm.sh
printf 'select 1 from dual;\nexit;\n' | \
    isql -s 127.0.0.1 -u sys -p MANAGER -sysdba
EOF
}

dbvm_client_query() {
    su -s /bin/bash - dbvm <<EOF
set -e
source /etc/profile.d/dbvm-client.sh
cd "\$ALTIBASE_HOME"
printf 'select 1 from dual;\nexit;\n' | \
ALTIBASE_HOME=/usr/lib/dbvm/${SERIES}/client \
LD_LIBRARY_PATH=/usr/lib/dbvm/${SERIES}/client/lib \
/usr/lib/dbvm/${SERIES}/client/bin/isql \
    -s 127.0.0.1 -port ${PORT} -u sys -p MANAGER
EOF
}

dbvm_ssl_query() {
    su -s /bin/bash - dbvm <<EOF
set -e
source /etc/profile.d/dbvm-client.sh
cd "\$ALTIBASE_HOME"
printf 'select 1 from dual;\nexit;\n' | \
ISQL_CONNECTION=SSL \
/usr/lib/dbvm/${SERIES}/client/bin/is \
    -s localhost -port ${SSL_PORT} \
    -ssl_ca /etc/dbvm/${SERIES}/server/cert/ca-cert.pem -ssl_verify \
    -u sys -p MANAGER
EOF
}

#===============================================================================
#  Installation
#===============================================================================

install_packages() {
    case "$FORMAT" in
        rpm)
            step "install RPM packages"
            dnf -y -q --setopt=tsflags= install \
                util-linux openssl diffutils \
                /pkgs/dbvm-server-*.rpm /pkgs/dbvm-client-*.rpm
            ;;
        deb)
            step "install DEB packages"
            # Slim Debian/Astra images exclude /usr/share/doc; VERSION is
            # checked below, so install documentation in the test container.
            rm -f /etc/dpkg/dpkg.cfg.d/excludes /etc/dpkg/dpkg.cfg.d/docker
            apt-get update -qq
            DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
                util-linux openssl diffutils \
                /pkgs/dbvm-server_*.deb /pkgs/dbvm-client_*.deb
            ;;
    esac
}

#===============================================================================
#  Checks
#===============================================================================

check_packages() {
    step "package verification"
    case "$FORMAT" in
        rpm)
            rpm -V dbvm-server dbvm-client
            rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE}\n' dbvm-server dbvm-client
            ;;
        deb)
            dpkg -V dbvm-server dbvm-client
            dpkg-query -W -f='${Package}-${Version}\n' dbvm-server dbvm-client
            ;;
    esac
}

check_mode() {
    local path=$1
    local expected=$2
    local actual
    actual=$(stat -c '%a %U:%G' "$path")
    [ "$actual" = "$expected" ] || \
        fail "$path: expected '$expected', got '$actual'"
    echo "$actual $path"
}

check_files() {
    step "DB Link files"
    for path in \
        /usr/lib/dbvm/${SERIES}/server/bin/altilinker.jar \
        /usr/lib/dbvm/${SERIES}/server/lib/Altibase.jar \
        /usr/lib/dbvm/${SERIES}/server/lib/Altibase7_3.jar \
        /usr/lib/dbvm/${SERIES}/server/lib/Altibase_t.jar \
        /etc/dbvm/${SERIES}/server/dblink.conf \
        /etc/dbvm/${SERIES}/server/dblink.conf.sample; do
        [ -f "$path" ] || fail "missing file: $path"
    done

    check_mode "/usr/lib/dbvm/${SERIES}/server/bin/altilinker.jar" "640 root:dbvm"
    check_mode "/usr/lib/dbvm/${SERIES}/server/lib/Altibase.jar" "640 root:dbvm"
    check_mode "/etc/dbvm/${SERIES}/server/dblink.conf" "640 dbvm:dbvm"
    cmp -s "/etc/dbvm/${SERIES}/server/dblink.conf" \
        "/etc/dbvm/${SERIES}/server/dblink.conf.sample" || \
        fail "dblink.conf is not a copy of dblink.conf.sample"
    grep -q '^ALTILINKER_ENABLE[[:space:]]*=[[:space:]]*0' \
        "/etc/dbvm/${SERIES}/server/dblink.conf" || \
        fail "ALTILINKER_ENABLE is not 0"
}

check_version() {
    step "installed VERSION files"
    local component file
    for component in server client; do
        file="/usr/share/doc/dbvm-${component}/VERSION"
        [ -f "$file" ] || fail "missing file: $file"
        grep -Fqx "NAME=dbvm-${component}" "$file" || fail "bad NAME in $file"
        grep -Fqx "VERSION=${VERSION}" "$file" || fail "bad VERSION in $file"
        grep -Fqx "RELEASE=${RELEASE}" "$file" || fail "bad RELEASE in $file"
        grep -Fqx "SERIES=${SERIES}" "$file" || fail "bad SERIES in $file"
        grep -Fqx "COMPONENT=${component}" "$file" || fail "bad COMPONENT in $file"
        cat "$file"
    done
}

wait_query() {
    local query=$1
    local output
    local last=
    local i
    for i in $(seq 1 30); do
        if output=$("$query" 2>&1); then
            printf '%s\n' "$output"
            return 0
        fi
        last=$output
        sleep 1
    done
    printf '%s\n' "$last" >&2
    return 1
}

check_server() {
    step "server create"
    run_checked "server create" dbvm_create

    step "server start + sysdba query"
    run_checked "server start" dbvm_start
    wait_query dbvm_sysdba_query || fail "sysdba query"
    run_checked "server stop" dbvm_stop
}

check_client() {
    step "client TCP query"
    run_checked "server start for client check" dbvm_start
    wait_query dbvm_client_query || fail "client TCP query"
    run_checked "server stop" dbvm_stop
}

check_ssl() {
    step "SSL setup"
    local certdir="/etc/dbvm/${SERIES}/server/cert"
    install -d -m 0750 -o dbvm -g dbvm "$certdir"
    openssl req -x509 -newkey rsa:2048 -sha256 -nodes -days 1 \
        -keyout "$certdir/server-key.pem" \
        -out "$certdir/server-cert.pem" \
        -subj "/CN=localhost" \
        -addext "subjectAltName=DNS:localhost,IP:127.0.0.1" >/dev/null 2>&1
    cp "$certdir/server-cert.pem" "$certdir/ca-cert.pem"
    chown dbvm:dbvm "$certdir"/*.pem
    chmod 0640 "$certdir"/*.pem

    sed -i \
        -e 's/^SSL_ENABLE = 0.*/SSL_ENABLE = 1/' \
        -e "s/^#*SSL_PORT_NO[[:space:]]*=.*/SSL_PORT_NO = ${SSL_PORT}/" \
        -e 's/^#SSL_CLIENT_AUTHENTICATION = 0.*/SSL_CLIENT_AUTHENTICATION = 0/' \
        -e 's/^#SSL_CIPHER_LIST = .*/SSL_CIPHER_LIST = ECDHE-RSA-AES256-GCM-SHA384:ECDHE-RSA-AES128-GCM-SHA256/' \
        -e "s|^#SSL_CA .*|SSL_CA = ${certdir}/ca-cert.pem|" \
        -e "s|^#SSL_CERT .*|SSL_CERT = ${certdir}/server-cert.pem|" \
        -e "s|^#SSL_KEY .*|SSL_KEY = ${certdir}/server-key.pem|" \
        "/etc/dbvm/${SERIES}/server/altibase.properties"

    step "server start + SSL query"
    run_checked "server start for SSL check" dbvm_start
    wait_query dbvm_ssl_query || fail "SSL query"
    run_checked "server stop" dbvm_stop
}

configure_ports() {
    step "configure ports"
    sed -i \
        -e "s/^PORT_NO[[:space:]]*=.*/PORT_NO = ${PORT}/" \
        "/etc/dbvm/${SERIES}/server/altibase.properties"
}

#===============================================================================
#  Main Execution Flow
#===============================================================================

install_packages
check_packages
check_files
check_version
configure_ports
check_server
check_client
check_ssl

echo "VALIDATION OK: target=${TARGET} format=${FORMAT}"
