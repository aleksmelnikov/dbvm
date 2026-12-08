#!/bin/bash
#
# Copyright (c) 2026 DBVM (dbvm.com). All rights reserved.
#
# SSL test (project/bundled OpenSSL): run the server with the BUNDLED OpenSSL
# (loaded from target/dep/lib or target/dep/lib64 via `dbenv.sh --with-libs`),
# connect an SSL client (`is`), and verify in V$SESSION that the session is
# established over SSL.
#
# Usage: bash script/ssl_test_with_project_openssl.sh
#
# Requires: a built project, and an already created database ($ALTIBASE_HOME/dbs).
# Certificates/key pair must exist under # $ALTIBASE_HOME/cert and 
# the CA under $SCRIPT_DIR/cert-ca (see docs/ssl-certificates.md).
#
# Note: SSL_ENABLE=1 and SSL_CLIENT_AUTHENTICATION=1 are expected in
# $ALTIBASE_HOME/conf/altibase.properties so that mutual authentication
# takes place.

set -e

# Project root is one level above this script location
SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd "${SCRIPT_DIR}/.." && pwd)

# ---------------------------------------------------------------------------
# Shared helper functions (identical across all SSL test scripts)
# ---------------------------------------------------------------------------
stop_server() {
    echo ">> stopping server..."
    if ${ALTIBASE_HOME}/bin/server status >/dev/null 2>&1 \
       && ps aux | grep -v grep | grep -q "${SERVER_BIN}"; then
        ${ALTIBASE_HOME}/bin/server stop >/dev/null 2>&1 || true
        sleep 3
    fi
}

start_server() {
    if ${ALTIBASE_HOME}/bin/server status >/dev/null 2>&1 \
       && ps aux | grep -v grep | grep -q "${SERVER_BIN}"; then
        echo ">> server already running"
    else
        echo ">> starting server..."
        START_OUT=$(${ALTIBASE_HOME}/bin/server start 2>&1)
        if ! echo "${START_OUT}" | grep -q "STARTUP Process SUCCESS"; then
            echo "${START_OUT}"
            echo "[FAIL] server did not start cleanly" >&2
            exit 1
        fi
        sleep 2
    fi
}

# ---------------------------------------------------------------------------
# Step 0: environment (project/bundled OpenSSL via --with-libs)
# ---------------------------------------------------------------------------
source "${ROOT_DIR}/dbenv.sh" --with-libs

echo "=============================================================="
echo "SSL TEST : PROJECT OpenSSL (bundled from target/dep/lib or lib64, via dbenv.sh --with-libs)"
echo "ALTIBASE_HOME: ${ALTIBASE_HOME}"
echo "LD_LIBRARY_PATH: ${LD_LIBRARY_PATH}"
echo "=============================================================="

SERVER_BIN="${ALTIBASE_HOME}/bin/altibase"

# The server resolves "libssl.so" via LD_LIBRARY_PATH/dlopen, so make sure the
# bundled library is actually present. It may be installed under target/dep/lib
# (OpenSSL 1.0.x) or target/dep/lib64 (OpenSSL 3.x).
BUNDLED_SSL="${ROOT_DIR}/target/dep/lib64/libssl.so"
if [ ! -e "${BUNDLED_SSL}" ]; then
    BUNDLED_SSL="${ROOT_DIR}/target/dep/lib/libssl.so"
fi
if [ ! -e "${BUNDLED_SSL}" ]; then
    echo "[FAIL] bundled library not found (looked in target/dep/lib64 and target/dep/lib)" >&2
    exit 1
fi

# ---------------------------------------------------------------------------
# Step 1: verify that SSL is enabled and certificates are present in the config
# ---------------------------------------------------------------------------
CONF="${ALTIBASE_HOME}/conf/altibase.properties"
if [ ! -f "${CONF}" ]; then
    echo "[FAIL] config not found: ${CONF} (create it from altibase.properties.release and enable SSL)" >&2
    exit 1
fi

# Read a config value from an uncommented "KEY = value" line.
get_cfg() {
    grep -E "^[[:space:]]*${1}[[:space:]]*=" "${CONF}" \
        | sed -E "s/^[[:space:]]*${1}[[:space:]]*=[[:space:]]*//; s/[[:space:]]*#.*//" \
        | head -1
}

# 1) SSL must be enabled
SSL_ENABLE=$(get_cfg SSL_ENABLE)
if [ "${SSL_ENABLE}" != "1" ]; then
    echo "[FAIL] SSL_ENABLE is not 1 in ${CONF} (found: '${SSL_ENABLE:-<unset>}'). Enable SSL to run this test." >&2
    exit 1
fi

# 2) Server certificate/key paths must point to existing files
server_cert=$(get_cfg SSL_CERT)
server_key=$(get_cfg SSL_KEY)
if [ -z "${server_cert}" ] || [ -z "${server_key}" ]; then
    echo "[FAIL] SSL_CERT / SSL_KEY are not set in ${CONF}" >&2
    exit 1
fi
# Paths in the config may start with '?' which expands to $ALTIBASE_HOME
expand_home() {
    local p="$1"
    echo "${p/\?/${ALTIBASE_HOME}}"
}
for f in "$(expand_home "${server_cert}")" "$(expand_home "${server_key}")"; do
    if [ ! -f "${f}" ]; then
        echo "[FAIL] server certificate/key file not found: ${f}" >&2
        exit 1
    fi
done

# 3) If mutual authentication is enabled, require the client cert/key and CA
SSL_CLIENT_AUTH=$(get_cfg SSL_CLIENT_AUTHENTICATION)
if [ "${SSL_CLIENT_AUTH}" = "1" ]; then
    ca=$(expand_home "$(get_cfg SSL_CA)")
    rcert="${ALTIBASE_HOME}/cert/client-cert.pem"
    rkey="${ALTIBASE_HOME}/cert/client-key.pem"
    for f in "${ca}" "${rcert}" "${rkey}"; do
        if [ ! -f "${f}" ]; then
            echo "[FAIL] mutual-auth file not found: ${f}" >&2
            exit 1
        fi
    done
fi

# ---------------------------------------------------------------------------
# Step 2: restart the server
# ---------------------------------------------------------------------------
stop_server
start_server

# Report which libssl/libcrypto the server actually loaded
SERVER_PID=$(pgrep -f "${SERVER_BIN}" | head -1)
if [ -n "${SERVER_PID}" ] && [ -r "/proc/${SERVER_PID}/maps" ]; then
    echo ">> libraries actually loaded by server pid ${SERVER_PID}:"
    grep -E "/(libssl|libcrypto)" "/proc/${SERVER_PID}/maps" 2>/dev/null \
        | awk '{print $6}' | sort -u
fi

# Find the SSL port from the config (default 20443)
SSL_PORT=$(get_cfg SSL_PORT_NO)
SSL_PORT=${SSL_PORT:-20443}

# ---------------------------------------------------------------------------
# Step 3: SSL client connection and V$SESSION check
# ---------------------------------------------------------------------------
CHECK_SQL=$(mktemp)
cat > "${CHECK_SQL}" <<'EOF'
set linesize 200;
set vertical on;
select id, db_username, comm_name, ssl_cipher
  from v$session where comm_name like 'SSL%';
quit;
EOF

export ISQL_CONNECTION=SSL
echo ">> connecting SSL client to localhost:${SSL_PORT} (mutual auth)..."
IS_OUT=$(${ALTIBASE_HOME}/bin/is -s localhost -port "${SSL_PORT}" \
    -ssl_ca "${SCRIPT_DIR}/cert-ca/ca-cert.pem" -ssl_verify \
    -ssl_cert "${ALTIBASE_HOME}/cert/client-cert.pem" \
    -ssl_key  "${ALTIBASE_HOME}/cert/client-key.pem" \
    -u sys -p manager \
    -f "${CHECK_SQL}" 2>&1)
rm -f "${CHECK_SQL}"

echo "${IS_OUT}"

# Verify: connection went over SSL and reports a real cipher
if echo "${IS_OUT}" | grep -q "ERR-91015"; then
    echo "[FAIL] SSL communication failure (ERR-91015)" >&2
    stop_server
    exit 1
fi
if ! echo "${IS_OUT}" | grep -q "SSL 127.0.0.1"; then
    echo "[FAIL] no SSL session found in V\$SESSION (comm_name does not start with SSL)" >&2
    stop_server
    exit 1
fi
if echo "${IS_OUT}" | grep -qE "TLS_|SSL_"; then
    echo ""
    echo "[PASS] PROJECT OpenSSL (bundled): SSL session established, cipher reported above."
else
    echo "[FAIL] no TLS/SSL cipher reported in the session" >&2
    stop_server
    exit 1
fi

# ---------------------------------------------------------------------------
# Step 4: stop the server
# ---------------------------------------------------------------------------
stop_server

echo "[DONE] Project OpenSSL test finished."
