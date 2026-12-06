# Copyright (c) 2026 DBVM (dbvm.com)
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# redos8-pkg.Dockerfile
FROM registry.red-soft.ru/ubi8/ubi:8.0.3-260922-amd64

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
