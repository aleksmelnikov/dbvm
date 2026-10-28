#!/bin/bash
#
# Copyright (c) 2026 DBVM (dbvm.com). All rights reserved.
#
# Zero out .pem and .key files containing "PRIVATE KEY" so that GitHub
# secret scanning no longer flags them.  Each file's mtime is preserved.
#
# Usage: bash script/zero_private_keys.sh [-n] <directory>
#        -n   dry-run: list files without zeroing
#
# Examples:
#   bash script/zero_private_keys.sh -n 3rdparty/openssl-3.5.0
#   bash script/zero_private_keys.sh 3rdparty/openssl-3.5.0

set -euo pipefail

DRY_RUN=false
while getopts "n" opt; do
    case "${opt}" in
        n) DRY_RUN=true ;;
        *) echo "Usage: $0 [-n] <directory>" >&2; exit 1 ;;
    esac
done
shift $((OPTIND - 1))

if [ $# -lt 1 ]; then
    echo "Usage: $0 [-n] <directory>" >&2
    exit 1
fi

TARGET_DIR="$1"

if [ ! -d "${TARGET_DIR}" ]; then
    echo "[FAIL] directory not found: ${TARGET_DIR}" >&2
    exit 1
fi

count=0
while IFS= read -r f; do
    if $DRY_RUN; then
        echo "[dry-run] would zero: ${f}"
    else
        mtime=$(stat -c '%Y' "${f}")
        : > "${f}"
        touch -d "@${mtime}" "${f}"
    fi
    count=$((count + 1))
done < <(grep -rl "PRIVATE KEY" "${TARGET_DIR}" --include="*.pem" --include="*.key" 2>/dev/null)

if $DRY_RUN; then
    echo "[dry-run] ${count} files in ${TARGET_DIR} would be zeroed."
else
    echo "Zeroed ${count} files in ${TARGET_DIR} (mtimes preserved)."
fi
