#!/bin/bash

# Copyright (c) 2026 DBVM (dbvm.com)
# SPDX-License-Identifier: AGPL-3.0-or-later

# Build and package DBVM for all targets in pkg/native/docker/targets.sh.
#
# Example:
#   ./release_packages.sh --version 7.3.0 --release 1 --jobs 4
#
# Example with the Git revision in the release:
#   sha=$(git rev-parse --short HEAD)
#   ./release_packages.sh --version 7.3.0 --release "1.g${sha}"
#
# --version and --release are required.
# --jobs is optional; when set, it is passed to the compile stage as -j N.
#
# Packages are written under target/packages; the subdirectories are
# defined in pkg/native/docker/targets.sh.

set -e  # Exit immediately if a command exits with a non-zero status

#===============================================================================
#  Configuration
#===============================================================================

readonly ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly COMPILE="${ROOT}/pkg/native/docker/docker_compile.sh"
readonly PACKAGE="${ROOT}/pkg/native/docker/docker_package.sh"
. "${ROOT}/pkg/native/docker/targets.sh"

VERSION=
RELEASE=
JOBS=

#===============================================================================
#  Help
#===============================================================================

show_help() {
    cat <<EOF
Usage: release_packages.sh --version VERSION --release RELEASE [--jobs N]

Builds native packages for every target in pkg/native/docker/targets.sh:

$(for entry in "${TARGETS[@]}"; do printf '  %s\n' "${entry%%|*}"; done)

Options:
  --version VERSION   upstream product version, for example 7.3.0
  --release RELEASE   package revision, for example 1
  --jobs N            parallel build jobs (passed to docker_compile.sh)
  -h, --help          show this help
EOF
}

error_exit() {
    echo "release_packages.sh: $*" >&2
    exit 1
}

#===============================================================================
#  Parse command line arguments
#===============================================================================

while [ "$#" -gt 0 ]; do
    case "$1" in
        --version)
            [ "$#" -ge 2 ] || error_exit "option $1 requires an argument"
            VERSION=$2
            shift 2
            ;;
        --release)
            [ "$#" -ge 2 ] || error_exit "option $1 requires an argument"
            RELEASE=$2
            shift 2
            ;;
        --jobs)
            [ "$#" -ge 2 ] || error_exit "option $1 requires an argument"
            JOBS=$2
            shift 2
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            error_exit "unknown argument: $1"
            ;;
    esac
done

[ -n "$VERSION" ] || error_exit "--version is required"
[ -n "$RELEASE" ] || error_exit "--release is required"
[ -x "$COMPILE" ] || error_exit "missing executable: $COMPILE"
[ -x "$PACKAGE" ] || error_exit "missing executable: $PACKAGE"

#===============================================================================
#  Main Execution Flow
#===============================================================================

for entry in "${TARGETS[@]}"; do
    target_parse "$entry" || error_exit "invalid target row: $entry"

    echo "==> ${target_name}: compile"
    if [ -n "$JOBS" ]; then
        "$COMPILE" --target "$target_key" --jobs "$JOBS"
    else
        "$COMPILE" --target "$target_key"
    fi

    case "$target_format" in
        rpm) label=RPM ;;
        deb) label=DEB ;;
    esac

    echo "==> ${target_name}: ${label}"
    "$PACKAGE" --target "$target_key" --format "$target_format" \
        --version "$VERSION" --release "$RELEASE"
done

echo "Packages written to ${ROOT}/target/packages"
