#!/usr/bin/env bash

# Copyright (c) 2026 DBVM (dbvm.com)
# SPDX-License-Identifier: AGPL-3.0-or-later

# Create native packages in target-distro containers.
#
# This is the host-side entry point: it builds the target images from
# targets.sh and runs package.sh inside them. The source tree is mounted
# read-only; the staging trees are consumed as-is.
#
# Release builds must produce those staging trees inside a matching distro
# container, otherwise the binaries keep the ABI of the host that built them.

set -euo pipefail

# HERE is pkg/native/docker; three levels up is the repository root.
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
. "$HERE/targets.sh"

usage() {
    cat <<EOF
Usage: docker_package.sh [--target TARGET] [--format rpm|deb|all]
                         [--source DIR] [--packages-dir DIR]
                         --version VERSION --release RELEASE

Defaults:
  --target   all targets in pkg/native/docker/targets.sh
  --format   all
  --source   repository root (three levels above this script)
  --packages-dir  <source>/target/packages

Targets:
$(for entry in "${TARGETS[@]}"; do printf '  %s\n' "${entry%%|*}"; done)

Required:
  --version  upstream product version, for example 7.3.0
  --release  package revision, for example 1

Options:
  --reuse-images reuse existing package images instead of rebuilding them
EOF
}

docker_error_exit() {
    echo "docker_package.sh: $*" >&2
    exit 1
}

TARGET=
FORMAT=all
SOURCE=$(CDPATH= cd -- "$HERE/../../.." && pwd)
PACKAGES_DIR="$SOURCE/target/packages"
VERSION=
RELEASE=
REUSE_IMAGES=no

while [ "$#" -gt 0 ]; do
    case "$1" in
        --target)
            [ "$#" -ge 2 ] || docker_error_exit "option $1 requires an argument"
            TARGET=$2
            shift 2
            ;;
        --format)
            [ "$#" -ge 2 ] || docker_error_exit "option $1 requires an argument"
            FORMAT=$2
            shift 2
            ;;
        --source)
            [ "$#" -ge 2 ] || docker_error_exit "option $1 requires an argument"
            SOURCE=$2
            shift 2
            ;;
        --packages-dir)
            [ "$#" -ge 2 ] || docker_error_exit "option $1 requires an argument"
            PACKAGES_DIR=$2
            shift 2
            ;;
        --version)
            [ "$#" -ge 2 ] || docker_error_exit "option $1 requires an argument"
            VERSION=$2
            shift 2
            ;;
        --release)
            [ "$#" -ge 2 ] || docker_error_exit "option $1 requires an argument"
            RELEASE=$2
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

case "$FORMAT" in
    rpm|deb|all) ;;
    *) docker_error_exit "unknown format: $FORMAT" ;;
esac

[ -n "$VERSION" ] || docker_error_exit "--version is required"
[ -n "$RELEASE" ] || docker_error_exit "--release is required"

if [ -n "$TARGET" ]; then
    target_found=0
    for entry in "${TARGETS[@]}"; do
        target_parse "$entry" || docker_error_exit "invalid target row: $entry"
        if [ "$target_key" = "$TARGET" ]; then
            target_found=1
            if [ "$FORMAT" = "all" ]; then
                FORMAT=$target_format
            fi
            [ "$FORMAT" = "$target_format" ] || \
                docker_error_exit "target $TARGET produces $target_format packages, not $FORMAT"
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
fi

# Docker requires absolute bind-mount paths. Normalize both directories
# after parsing, and create the package directory before resolving it.
[ -d "$SOURCE" ] || docker_error_exit "source directory not found: $SOURCE"
SOURCE=$(CDPATH= cd -- "$SOURCE" && pwd)

[ -n "$PACKAGES_DIR" ] || docker_error_exit "--packages-dir is empty"
mkdir -p "$PACKAGES_DIR"
PACKAGES_DIR=$(CDPATH= cd -- "$PACKAGES_DIR" && pwd)

[ -d "$SOURCE/altipkgdir_server" ] || docker_error_exit "missing $SOURCE/altipkgdir_server"
[ -d "$SOURCE/altipkgdir_client" ] || docker_error_exit "missing $SOURCE/altipkgdir_client"
command -v docker >/dev/null 2>&1 || docker_error_exit "docker not found"

HOST_UID=$(id -u)
HOST_GID=$(id -g)

# Use the host user inside the container so generated packages are not owned
# by root on the host. HOME=/tmp gives rpmbuild a writable home directory.
SRC_MOUNT="$SOURCE:/dbvm:ro"
OUT_MOUNT="$PACKAGES_DIR:/out"
if command -v selinuxenabled >/dev/null 2>&1 && selinuxenabled; then
    SRC_MOUNT="$SRC_MOUNT,z"
    OUT_MOUNT="$OUT_MOUNT,z"
fi

make_image() {
    local tag=$1
    local dockerfile=$2
    if [ "$REUSE_IMAGES" = "yes" ] && docker image inspect "$tag" >/dev/null 2>&1; then
        echo "Reusing existing package image: $tag"
    else
        docker build -t "$tag" -f "$dockerfile" "$HERE"
    fi
}

found=0
for entry in "${TARGETS[@]}"; do
    target_parse "$entry" || docker_error_exit "invalid target row: $entry"

    if [ -n "$TARGET" ] && [ "$target_key" != "$TARGET" ]; then
        continue
    fi
    if [ "$FORMAT" != "all" ] && [ "$FORMAT" != "$target_format" ]; then
        continue
    fi

    found=1
    packages_dir="$PACKAGES_DIR/$packages_subdir"
    mkdir -p "$packages_dir"
    make_image "$package_image" "$HERE/$package_dockerfile"
    docker run --rm \
        --tmpfs /tmp:rw,exec,nosuid,size=4g,mode=1777 \
        -u "$HOST_UID:$HOST_GID" \
        -e HOME=/tmp \
        -v "$SRC_MOUNT" \
        -v "$OUT_MOUNT" \
        -w /dbvm \
        "$package_image" \
        /dbvm/pkg/native/package.sh \
            --format "$target_format" \
            --source-root /dbvm \
            --server-root /dbvm/altipkgdir_server \
            --client-root /dbvm/altipkgdir_client \
            --version "$VERSION" \
            --release "$RELEASE" \
            --rpm-dist "$rpm_dist" \
            --deb-dist "$deb_dist" \
            --packages-dir "/out/$packages_subdir"
done

[ "$found" = 1 ] || docker_error_exit "no target for format: $FORMAT"

echo "Packages written under: $PACKAGES_DIR"
