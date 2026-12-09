#!/usr/bin/env bash
# Copyright (c) 2026 DBVM (dbvm.com)
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# Entrypoint for DBVM demo containers built from dbvm-server/dbvm-client
# packages. The flow follows the original Altibase demo entrypoint: create
# the database on first start, optionally run a SQL file, and keep the
# server in the foreground.

set -euo pipefail

ALTIBASE_HOME="${ALTIBASE_HOME:-/home/altibase/altibase_home}"
MODE="${MODE:-daemon}"
FILE="${FILE:-}"
USER_ID="${USER_ID:-sys}"
USER_PASSWD="${USER_PASSWD:-manager}"
DB_SIZE="${DB_SIZE:-10}"
DB_CHARSET="${DB_CHARSET:-UTF8}"
NATIONAL_CHARSET="${NATIONAL_CHARSET:-UTF8}"

export ALTIBASE_HOME
export ALTIBASE_PORT_NO="${ALTIBASE_PORT_NO:-20300}"
export ALTIBASE_NLS_USE="${ALTIBASE_NLS_USE:-UTF8}"
export PATH="${ALTIBASE_HOME}/bin:${PATH}"
export LD_LIBRARY_PATH="${ALTIBASE_HOME}/lib${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"

if [ -z "${JAVA_HOME:-}" ] && command -v java >/dev/null 2>&1; then
    JAVA_HOME="$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")"
    export JAVA_HOME
fi

run_dbvm() {
    local command="$1"
    local home_q
    local prefix

    home_q=$(printf '%q' "${ALTIBASE_HOME}")
    prefix=". /etc/profile.d/dbvm.sh 2>/dev/null || true; "
    prefix+="export ALTIBASE_HOME=${home_q}; "
    prefix+='export PATH="$ALTIBASE_HOME/bin:$PATH"; '
    prefix+='export LD_LIBRARY_PATH="$ALTIBASE_HOME/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"; '
    prefix+="export JAVA_HOME=$(printf '%q' "${JAVA_HOME:-}"); "

    if [ "$(id -u)" -eq 0 ]; then
        su - dbvm -c "${prefix}${command}"
    else
        bash -c "${prefix}${command}"
    fi
}

set_replication_port_no() {
    local port="${MASTER_REP_PORT:-}"
    local properties="${ALTIBASE_HOME}/conf/altibase.properties"

    [ -n "${port}" ] || return 0
    [ -f "${properties}" ] || return 0

    sed -i "s/^REPLICATION_PORT_NO[[:space:]]*=.*/REPLICATION_PORT_NO                   = ${port}/" "${properties}"
}

db_create() {
    echo "[dbvm-entrypoint] creating database"

    run_dbvm "cd $(printf '%q' "${ALTIBASE_HOME}") && isql -u sys -p manager -sysdba -noprompt" <<EOF
startup process;
CREATE DATABASE mydb INITSIZE=${DB_SIZE}M NOARCHIVELOG CHARACTER SET ${DB_CHARSET} NATIONAL CHARACTER SET ${NATIONAL_CHARSET};
shutdown abort;
quit;
EOF

    run_dbvm "cd $(printf '%q' "${ALTIBASE_HOME}") && isql -u sys -p manager -sysdba -noprompt" <<EOF
startup service;
quit;
EOF

    if [ "${USER_ID}" != "sys" ]; then
        run_dbvm "cd $(printf '%q' "${ALTIBASE_HOME}") && isql -u sys -p manager -sysdba -noprompt" <<EOF
CREATE USER ${USER_ID} IDENTIFIED BY ${USER_PASSWD};
quit;
EOF
    fi
}

start_server() {
    echo "[dbvm-entrypoint] starting server"
    run_dbvm "cd $(printf '%q' "${ALTIBASE_HOME}") && server start"
}

run_file() {
    [ -n "${FILE}" ] || return 0
    if [ ! -f "${FILE}" ]; then
        echo "[dbvm-entrypoint] SQL file not found: ${FILE}" >&2
        exit 1
    fi
    if [ ! -r "${FILE}" ]; then
        echo "[dbvm-entrypoint] SQL file is not readable: ${FILE}" >&2
        exit 1
    fi
    echo "[dbvm-entrypoint] running SQL file: ${FILE}"
    run_dbvm "cd $(printf '%q' "${ALTIBASE_HOME}") && isql -s localhost -u $(printf '%q' "${USER_ID}") -p $(printf '%q' "${USER_PASSWD}") -silent" < "${FILE}"
}

[ -x "${ALTIBASE_HOME}/bin/server" ] || {
    echo "[dbvm-entrypoint] dbvm-server is not installed at ${ALTIBASE_HOME}" >&2
    exit 1
}
[ -x "${ALTIBASE_HOME}/bin/isql" ] || {
    echo "[dbvm-entrypoint] dbvm-client tools are not installed at ${ALTIBASE_HOME}" >&2
    exit 1
}

set_replication_port_no

db_exists=false
if [ -f "${ALTIBASE_HOME}/dbs/system001.dbf" ]; then
    db_exists=true
fi

case "${MODE}" in
    daemon)
        if [ "${db_exists}" = true ]; then
            start_server
        else
            db_create
        fi
        run_file
        echo "[dbvm-entrypoint] server is ready on port 20300"
        tail -f /dev/null
        ;;
    isql)
        if [ "${db_exists}" = true ]; then
            start_server
        else
            db_create
        fi
        run_dbvm "cd $(printf '%q' "${ALTIBASE_HOME}") && isql -s localhost -u $(printf '%q' "${USER_ID}") -p $(printf '%q' "${USER_PASSWD}")"
        ;;
    shell)
        if [ "${db_exists}" = true ]; then
            start_server
        else
            db_create
        fi
        run_file
        if [ "$(id -u)" -eq 0 ]; then
            exec su - dbvm
        else
            exec bash
        fi
        ;;
    *)
        echo "Usage: MODE=daemon|isql|shell" >&2
        exit 1
        ;;
esac
