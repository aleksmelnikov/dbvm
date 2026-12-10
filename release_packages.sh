#!/bin/bash

# Copyright (c) 2026 DBVM (dbvm.com)
# SPDX-License-Identifier: AGPL-3.0-or-later

# Build and package selected DBVM targets from pkg/native/docker/targets.sh.
#
# Examples:
#   ./release_packages.sh --version 7.3.0 --release 1
#   ./release_packages.sh --version 7.3.0 --release 1 --group certified
#   ./release_packages.sh --version 7.3.0 --release 1 --target redos8
#
# Example with the Git revision in the release:
#   sha=$(git rev-parse --short HEAD)
#   ./release_packages.sh --version 7.3.0 --release "1.g${sha}"
#
# --version and --release are required.
# --jobs is optional; without it, the compile stage uses all available cores.
# --skip-compile packages the existing staging and requires one target.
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
readonly GROUP_NAMES="base certified release rpm deb all"
. "${ROOT}/pkg/native/docker/targets.sh"

VERSION=
RELEASE=
JOBS=
SKIP_COMPILE=no
REUSE_IMAGES=no
SELECTED_TARGETS=()
SELECTED_GROUPS=()

#===============================================================================
#  Help
#===============================================================================

show_help() {
    cat <<EOF
Usage: release_packages.sh --version VERSION --release RELEASE [options]

Options:
  --version VERSION   upstream product version, for example 7.3.0
  --release RELEASE   package revision, for example 1
  --jobs N            parallel build jobs (passed to docker_compile.sh)
  --target TARGET     target key, may be repeated
  --group GROUP       target group: base, certified, release, rpm, deb, all
                      may be repeated or comma-separated (default: release)
  --skip-compile      package existing staging; requires one target
  --reuse-images      reuse existing compile/package images
  -h, --help          show this help

Targets:
$(for entry in "${TARGETS[@]}"; do printf '  %s\n' "${entry%%|*}"; done)

Groups:
  base       Rocky Linux 9/10, Debian 12/13, Ubuntu 24.04
  certified  RED OS 8/7.3, Astra Linux 1.7/1.8
  release    base + certified (default)
  rpm        all RPM targets
  deb        all DEB targets
  all        every target in targets.sh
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
        --target)
            [ "$#" -ge 2 ] || error_exit "option $1 requires an argument"
            SELECTED_TARGETS+=("$2")
            shift 2
            ;;
        --group)
            [ "$#" -ge 2 ] || error_exit "option $1 requires an argument"
            IFS=',' read -r -a groups <<< "$2"
            for group in "${groups[@]}"; do
                case ",${GROUP_NAMES// /,}," in
                    *",${group},"*) SELECTED_GROUPS+=("$group") ;;
                    *) error_exit "unknown group: $group" ;;
                esac
            done
            shift 2
            ;;
        --reuse-images)
            REUSE_IMAGES=yes
            shift
            ;;
        --skip-compile)
            SKIP_COMPILE=yes
            shift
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
#  Select targets
#===============================================================================

if [ "${#SELECTED_TARGETS[@]}" -gt 0 ]; then
    selected=()
    for requested in "${SELECTED_TARGETS[@]}"; do
        found=0
        for entry in "${TARGETS[@]}"; do
            target_parse "$entry" || error_exit "invalid target row: $entry"
            if [ "$target_key" = "$requested" ]; then
                selected+=("$entry")
                found=1
                break
            fi
        done
        [ "$found" = 1 ] || error_exit "unknown target: $requested"
    done
else
    [ "${#SELECTED_GROUPS[@]}" -gt 0 ] || SELECTED_GROUPS=(release)
    selected=()
    for entry in "${TARGETS[@]}"; do
        target_parse "$entry" || error_exit "invalid target row: $entry"
        matched=0
        for group in "${SELECTED_GROUPS[@]}"; do
            if [ "$group" = "all" ]; then
                matched=1
                break
            fi
            case ",${target_groups}," in
                *",${group},"*)
                    matched=1
                    break
                    ;;
            esac
        done
        [ "$matched" = 1 ] && selected+=("$entry")
    done
    [ "${#selected[@]}" -gt 0 ] || \
        error_exit "no targets matched groups: ${SELECTED_GROUPS[*]}"
fi

if [ "$SKIP_COMPILE" = "yes" ] && [ "${#selected[@]}" -ne 1 ]; then
    error_exit "--skip-compile requires exactly one selected target"
fi

#===============================================================================
#  Main Execution Flow
#===============================================================================

for entry in "${selected[@]}"; do
    target_parse "$entry" || error_exit "invalid target row: $entry"

    if [ "$SKIP_COMPILE" = "no" ]; then
        echo "==> ${target_name}: compile"
        compile_args=(--target "$target_key")
        if [ -n "$JOBS" ]; then
            compile_args+=(--jobs "$JOBS")
        fi
        if [ "$REUSE_IMAGES" = "yes" ]; then
            compile_args+=(--reuse-images)
        fi
        "$COMPILE" "${compile_args[@]}"
    else
        echo "==> ${target_name}: compile skipped"
    fi

    case "$target_format" in
        rpm) label=RPM ;;
        deb) label=DEB ;;
    esac

    echo "==> ${target_name}: ${label}"
    package_args=(--target "$target_key" --format "$target_format" \
        --version "$VERSION" --release "$RELEASE")
    if [ "$REUSE_IMAGES" = "yes" ]; then
        package_args+=(--reuse-images)
    fi
    "$PACKAGE" "${package_args[@]}"
done

echo "Packages written to ${ROOT}/target/packages"
