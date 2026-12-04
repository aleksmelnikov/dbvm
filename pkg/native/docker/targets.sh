#!/usr/bin/env bash

# Copyright (c) 2026 DBVM (dbvm.com)
# SPDX-License-Identifier: AGPL-3.0-or-later

# Native package target table.
#
# Fields, separated by '|':
#   1  target key
#   2  display name
#   3  package format: rpm or deb
#   4  compile image tag
#   5  compile Dockerfile
#   6  package image tag
#   7  package Dockerfile
#   8  output subdirectory under target/packages
#   9  RPM dist tag without the leading dot (empty for DEB)
#  10  Debian release tag without the leading plus (empty for RPM)

TARGETS=(
    'rocky9|Rocky Linux 9|rpm|dbvm-compile:rocky9|rocky9-compile.Dockerfile|dbvm-pkg:rocky9|rocky9-pkg.Dockerfile|rpm/el9|el9|'
    'redos8|RED OS 8|rpm|dbvm-compile:redos8|redos8-compile.Dockerfile|dbvm-pkg:redos8|redos8-pkg.Dockerfile|rpm/red80|red80|'
    'debian12|Debian 12|deb|dbvm-compile:debian12|debian12-compile.Dockerfile|dbvm-pkg:debian12|debian12-pkg.Dockerfile|deb/debian12||deb12'
    'astra1.8.7|Astra Linux 1.8.7|deb|dbvm-compile:astra1.8.7|astra1.8.7-compile.Dockerfile|dbvm-pkg:astra1.8.7|astra1.8.7-pkg.Dockerfile|deb/astra1.8.7||astra1.8.7'
)

# Parse one target row into the target_* variables. Named read variables are
# used instead of read -a because the last field may be empty (Rocky has no
# Debian tag); read -a drops a trailing empty field.
target_parse() {
    local entry=$1
    local pipes

    # Ten fields must have exactly nine separators. This also rejects a '|'
    # inside a field instead of silently shifting the remaining values.
    pipes=${entry//[^|]/}
    [ "${#pipes}" -eq 9 ] || return 1

    IFS='|' read -r target_key target_name target_format \
        compile_image compile_dockerfile package_image package_dockerfile \
        packages_subdir rpm_dist deb_dist <<< "$entry"

    [ -n "$target_key" ] || return 1
    [ -n "$target_name" ] || return 1
    [ -n "$target_format" ] || return 1
    [ -n "$compile_image" ] || return 1
    [ -n "$compile_dockerfile" ] || return 1
    [ -n "$package_image" ] || return 1
    [ -n "$package_dockerfile" ] || return 1
    [ -n "$packages_subdir" ] || return 1

    case "$target_format" in
        rpm|deb) ;;
        *) return 1 ;;
    esac
}
