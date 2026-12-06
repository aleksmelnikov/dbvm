# Copyright (c) 2026 DBVM (dbvm.com)
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# astra1.7-compile.Dockerfile
FROM registry.astralinux.ru/astra/ubi17:1.7.1-mg13.1.2

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        build-essential \
        gdb \
        wget \
        autoconf \
        automake \
        libtool \
        gawk \
        m4 \
        perl \
        git \
        cmake \
        tar \
        gzip \
        bzip2 \
        xz-utils \
        findutils \
        file \
        binutils \
        ca-certificates \
        gettext \
        texinfo \
        zlib1g-dev \
        libaio-dev \
        pkg-config \
        openjdk-11-jdk-headless \
        clang \
    && rm -rf /var/lib/apt/lists/*

# The build system is GCC-oriented. /usr/local/bin precedes /usr/bin in
# PATH, so plain symlinks make gcc/g++ resolve to Clang without any wrapper.
RUN ln -sf /usr/bin/clang /usr/local/bin/gcc \
    && ln -sf /usr/bin/clang++ /usr/local/bin/g++

WORKDIR /dbvm
