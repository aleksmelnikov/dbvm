#!/usr/bin/env bash

# Copyright (c) 2026 DBVM (dbvm.com)
# SPDX-License-Identifier: AGPL-3.0-or-later

# Compile DBVM sources inside a target-distro container and leave the altipkg
# staging directories in the source tree for the package stage.
#
# This is the build-stage counterpart of docker_package.sh. The source
# tree is mounted read-write because ./build.sh and make dist_* create
# target/dep, altibase_home and altipkgdir_* in place.

set -euo pipefail

# HERE is pkg/native/docker; three levels up is the repository root.
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
. "$HERE/targets.sh"

usage() {
    cat <<EOF
Usage: docker_compile.sh [--target TARGET] [--source DIR]
                               [--jobs N]

Defaults:
  --target first entry in pkg/native/docker/targets.sh
  --source repository root (three levels above this script)

Targets:
$(for entry in "${TARGETS[@]}"; do printf '  %s\n' "${entry%%|*}"; done)

The compile stage produces:
  <source>/altipkgdir_server
  <source>/altipkgdir_client

Run docker_package.sh afterwards to create RPM/DEB packages.
EOF
}

docker_error_exit() {
    echo "docker_compile.sh: $*" >&2
    exit 1
}

TARGET=${TARGETS[0]%%|*}
SOURCE=$(CDPATH= cd -- "$HERE/../../.." && pwd)
JOBS=
REUSE_IMAGES=no

while [ "$#" -gt 0 ]; do
    case "$1" in
        --target)
            [ "$#" -ge 2 ] || docker_error_exit "option $1 requires an argument"
            TARGET=$2
            shift 2
            ;;
        --source)
            [ "$#" -ge 2 ] || docker_error_exit "option $1 requires an argument"
            SOURCE=$2
            shift 2
            ;;
        --jobs)
            [ "$#" -ge 2 ] || docker_error_exit "option $1 requires an argument"
            JOBS=$2
            shift 2
            ;;
        --reuse-images)
            REUSE_IMAGES=yes
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            docker_error_exit "unknown argument: $1"
            ;;
    esac
done

target_found=0
for entry in "${TARGETS[@]}"; do
    target_parse "$entry" || docker_error_exit "invalid target row: $entry"
    if [ "$target_key" = "$TARGET" ]; then
        target_found=1
        break
    fi
done

if [ "$target_found" != 1 ]; then
    available=
    for entry in "${TARGETS[@]}"; do
        available="$available ${entry%%|*}"
    done
    docker_error_exit "unknown target: $TARGET (available:$available)"
fi

[ -d "$SOURCE" ] || docker_error_exit "source directory not found: $SOURCE"
SOURCE=$(CDPATH= cd -- "$SOURCE" && pwd)

[ -x "$SOURCE/build.sh" ] || docker_error_exit "missing executable: $SOURCE/build.sh"
[ -d "$SOURCE/3rdparty" ] || docker_error_exit "missing directory: $SOURCE/3rdparty"
command -v docker >/dev/null 2>&1 || docker_error_exit "docker not found"

HOST_UID=$(id -u)
HOST_GID=$(id -g)

SRC_MOUNT="$SOURCE:/dbvm"
if command -v selinuxenabled >/dev/null 2>&1 && selinuxenabled; then
    SRC_MOUNT="$SRC_MOUNT,z"
fi

TAG=$compile_image
DOCKERFILE="$HERE/$compile_dockerfile"

COMPILE_ARGS=
if [ -n "$JOBS" ]; then
    COMPILE_ARGS="-j $JOBS"
fi

if [ "$REUSE_IMAGES" = "yes" ] && docker image inspect "$TAG" >/dev/null 2>&1; then
    echo "Reusing existing compile image: $TAG"
else
    docker build -t "$TAG" -f "$DOCKERFILE" "$HERE"
fi

docker run --rm \
    --tmpfs /tmp:rw,exec,nosuid,size=4g,mode=1777 \
    -u "$HOST_UID:$HOST_GID" \
    -e HOME=/tmp \
    -v "$SRC_MOUNT" \
    -w /dbvm \
    "$TAG" \
    /bin/bash -lc "./build.sh $COMPILE_ARGS && source ./dbenv.sh && make dist_server dist_client"

for component in server client; do
    [ -d "$SOURCE/altipkgdir_$component" ] || \
        docker_error_exit "build finished without altipkgdir_$component"
done

echo "Build stage finished:"
echo "  $SOURCE/altipkgdir_server"
echo "  $SOURCE/altipkgdir_client"
echo "Run docker_package.sh to create packages."
