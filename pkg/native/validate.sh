#!/bin/bash

# Copyright (c) 2026 DBVM (dbvm.com)
# SPDX-License-Identifier: AGPL-3.0-or-later

# Validate installed packages in clean target-distribution containers.
#
# Examples:
#   ./pkg/native/validate.sh --version 7.3.0 --release 1
#   ./pkg/native/validate.sh --version 7.3.0 --release 1 --group certified
#   ./pkg/native/validate.sh --version 7.3.0 --release 1 --target redos8
#   ./pkg/native/validate.sh --version 7.3.0 --release 1 --target astra1.8
#   ./pkg/native/validate.sh --version 7.3.0 --release 1 --group base
#
# Test another build of the same OS:
#   ./pkg/native/validate.sh --version 7.3.0 --release 1 \
#       --target redos8 \
#       --test-image registry.red-soft.ru/ubi8/ubi:8.0.4-261215
#
# Check another server port pair:
#   ./pkg/native/validate.sh --version 7.3.0 --release 1 \
#       --target redos8 --port 20301 --ssl-port 20444
#
# The test image defaults to the target table value. Use --test-image to
# override it for a single target run.

set -euo pipefail

#===============================================================================
#  Configuration
#===============================================================================

readonly current_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly repository_dir="$(cd "${current_dir}/../.." && pwd)"
readonly container_script="${current_dir}/validate-container.sh"
readonly GROUP_NAMES="base certified release rpm deb all"
. "${current_dir}/docker/targets.sh"

VERSION=
RELEASE=
PORT=20300
SSL_PORT=20443
PACKAGES_DIR="${repository_dir}/target/packages"
TEST_IMAGE_OVERRIDE=
SELECTED_TARGETS=()
SELECTED_GROUPS=()

#===============================================================================
#  Help
#===============================================================================

show_help() {
    cat <<EOF
Usage: validate.sh --version VERSION --release RELEASE [options]

Options:
  --version VERSION     product version, for example 7.3.0
  --release RELEASE     package revision, for example 1
  --target TARGET       target key, may be repeated
  --group GROUP         base, certified, release, rpm, deb or all
                        may be repeated or comma-separated (default: release)
  --port PORT           server TCP port (default: 20300)
  --ssl-port PORT       server SSL port (default: 20443)
  --test-image IMAGE    override the target test image (one target only)
  --packages-dir DIR    package root (default: target/packages)
  -h, --help            show this help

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
    echo "validate.sh: $*" >&2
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
        --port)
            [ "$#" -ge 2 ] || error_exit "option $1 requires an argument"
            PORT=$2
            shift 2
            ;;
        --ssl-port)
            [ "$#" -ge 2 ] || error_exit "option $1 requires an argument"
            SSL_PORT=$2
            shift 2
            ;;
        --test-image)
            [ "$#" -ge 2 ] || error_exit "option $1 requires an argument"
            TEST_IMAGE_OVERRIDE=$2
            shift 2
            ;;
        --packages-dir)
            [ "$#" -ge 2 ] || error_exit "option $1 requires an argument"
            PACKAGES_DIR=$2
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
case "$PORT" in
    ''|*[!0-9]*) error_exit "invalid TCP port: $PORT" ;;
esac
case "$SSL_PORT" in
    ''|*[!0-9]*) error_exit "invalid SSL port: $SSL_PORT" ;;
esac
[ "$PORT" -ge 1 ] && [ "$PORT" -le 65535 ] || error_exit "invalid TCP port: $PORT"
[ "$SSL_PORT" -ge 1 ] && [ "$SSL_PORT" -le 65535 ] || error_exit "invalid SSL port: $SSL_PORT"
[ -x "$container_script" ] || error_exit "missing executable: $container_script"
command -v docker >/dev/null 2>&1 || error_exit "docker not found"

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

if [ -n "$TEST_IMAGE_OVERRIDE" ] && [ "${#selected[@]}" -ne 1 ]; then
    error_exit "--test-image requires exactly one selected target"
fi

[ -d "$PACKAGES_DIR" ] || error_exit "package directory not found: $PACKAGES_DIR"
PACKAGES_DIR=$(cd "$PACKAGES_DIR" && pwd)

#===============================================================================
#  Main Execution Flow
#===============================================================================

for entry in "${selected[@]}"; do
    target_parse "$entry" || error_exit "invalid target row: $entry"
    package_dir="${PACKAGES_DIR}/${packages_subdir}"
    test_image="${TEST_IMAGE_OVERRIDE:-$target_test_image}"

    [ -d "$package_dir" ] || error_exit "package directory not found: $package_dir"
    case "$target_format" in
        rpm)
            ls "$package_dir"/dbvm-server-*.rpm >/dev/null 2>&1 || \
                error_exit "dbvm-server RPM not found in $package_dir"
            ls "$package_dir"/dbvm-client-*.rpm >/dev/null 2>&1 || \
                error_exit "dbvm-client RPM not found in $package_dir"
            ;;
        deb)
            ls "$package_dir"/dbvm-server_*.deb >/dev/null 2>&1 || \
                error_exit "dbvm-server DEB not found in $package_dir"
            ls "$package_dir"/dbvm-client_*.deb >/dev/null 2>&1 || \
                error_exit "dbvm-client DEB not found in $package_dir"
            ;;
    esac

    echo "==> ${target_name}: validate in ${test_image}"
    docker run --rm \
        --entrypoint /bin/bash \
        -v "${package_dir}:/pkgs:ro" \
        -v "${container_script}:/validate-container.sh:ro" \
        "$test_image" \
        /validate-container.sh \
            --target "$target_key" \
            --format "$target_format" \
            --version "$VERSION" \
            --release "$RELEASE" \
            --port "$PORT" \
            --ssl-port "$SSL_PORT"
done

echo "Validation complete: ${#selected[@]} target(s)"
