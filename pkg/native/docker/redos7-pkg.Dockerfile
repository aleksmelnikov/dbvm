# Copyright (c) 2026 DBVM (dbvm.com)
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# redos7-pkg.Dockerfile
FROM registry.red-soft.ru/ubi7/ubi:7.3.7-260907

RUN dnf -y install \
        rpm-build \
        file \
        binutils \
        findutils \
        gzip \
        tar \
        shadow-utils \
        systemd-rpm-macros \
    && dnf clean all

WORKDIR /dbvm
