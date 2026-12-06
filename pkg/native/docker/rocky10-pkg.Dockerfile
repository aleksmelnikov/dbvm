# Copyright (c) 2026 DBVM (dbvm.com)
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# rocky10-pkg.Dockerfile
FROM rockylinux/rockylinux:10.0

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
