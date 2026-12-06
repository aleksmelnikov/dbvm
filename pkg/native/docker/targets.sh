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
#  11  comma-separated release groups
#  12  clean test image for installation checks

TARGETS=(
    'rocky9|Rocky Linux 9|rpm|dbvm-compile:rocky9|rocky9-compile.Dockerfile|dbvm-pkg:rocky9|rocky9-pkg.Dockerfile|rpm/el9|el9||base,rpm,release|rockylinux:9.0'
    'rocky10|Rocky Linux 10|rpm|dbvm-compile:rocky10|rocky10-compile.Dockerfile|dbvm-pkg:rocky10|rocky10-pkg.Dockerfile|rpm/el10|el10||base,rpm,release|rockylinux/rockylinux:10.0'
    'redos8|RED OS 8|rpm|dbvm-compile:redos8|redos8-compile.Dockerfile|dbvm-pkg:redos8|redos8-pkg.Dockerfile|rpm/red80|red80||certified,rpm,release|registry.red-soft.ru/ubi8/ubi:8.0.3-260922-amd64'
    'redos7|RED OS 7.3|rpm|dbvm-compile:redos7|redos7-compile.Dockerfile|dbvm-pkg:redos7|redos7-pkg.Dockerfile|rpm/red73|el7||certified,rpm,release|registry.red-soft.ru/ubi7/ubi:7.3.7-260907'
    'debian12|Debian 12|deb|dbvm-compile:debian12|debian12-compile.Dockerfile|dbvm-pkg:debian12|debian12-pkg.Dockerfile|deb/debian12||deb12|base,deb,release|debian:12.0'
    'debian13|Debian 13|deb|dbvm-compile:debian13|debian13-compile.Dockerfile|dbvm-pkg:debian13|debian13-pkg.Dockerfile|deb/debian13||deb13|base,deb,release|debian:13.0'
    'ubuntu24|Ubuntu 24.04 LTS|deb|dbvm-compile:ubuntu24|ubuntu24-compile.Dockerfile|dbvm-pkg:ubuntu24|ubuntu24-pkg.Dockerfile|deb/ubuntu24||ubuntu24|base,deb,release|ubuntu:noble-20240423'
    'astra1.7|Astra Linux 1.7|deb|dbvm-compile:astra1.7|astra1.7-compile.Dockerfile|dbvm-pkg:astra1.7|astra1.7-pkg.Dockerfile|deb/astra1.7||astra1.7|certified,deb,release|registry.astralinux.ru/astra/ubi17:1.7.1-mg13.1.2'
    'astra1.8|Astra Linux 1.8|deb|dbvm-compile:astra1.8|astra1.8-compile.Dockerfile|dbvm-pkg:astra1.8|astra1.8-pkg.Dockerfile|deb/astra1.8||astra1.8|certified,deb,release|registry.astralinux.ru/astra/ubi18:1.8.1'
)

# Parse one target row into the target_* variables. Named read variables are
# used instead of read -a because the last field may be empty (Rocky has no
# Debian tag); read -a drops a trailing empty field.
target_parse() {
    local entry=$1
    local pipes

    # Twelve fields must have exactly eleven separators. This also rejects a
    # '|' inside a field instead of silently shifting the remaining values.
    pipes=${entry//[^|]/}
    [ "${#pipes}" -eq 11 ] || return 1

    IFS='|' read -r target_key target_name target_format \
        compile_image compile_dockerfile package_image package_dockerfile \
        packages_subdir rpm_dist deb_dist target_groups target_test_image <<< "$entry"

    [ -n "$target_key" ] || return 1
    [ -n "$target_name" ] || return 1
    [ -n "$target_format" ] || return 1
    [ -n "$compile_image" ] || return 1
    [ -n "$compile_dockerfile" ] || return 1
    [ -n "$package_image" ] || return 1
    [ -n "$package_dockerfile" ] || return 1
    [ -n "$packages_subdir" ] || return 1
    [ -n "$target_groups" ] || return 1
    [ -n "$target_test_image" ] || return 1

    case "$target_format" in
        rpm|deb) ;;
        *) return 1 ;;
    esac
}
