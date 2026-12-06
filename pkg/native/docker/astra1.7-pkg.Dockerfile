# Copyright (c) 2026 DBVM (dbvm.com)
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# astra1.7-pkg.Dockerfile
FROM registry.astralinux.ru/astra/ubi17:1.7.1-mg13.1.2

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        dpkg-dev \
        fakeroot \
        binutils \
        file \
        libncurses6 \
        findutils \
        gzip \
        tar \
        ca-certificates \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /dbvm
