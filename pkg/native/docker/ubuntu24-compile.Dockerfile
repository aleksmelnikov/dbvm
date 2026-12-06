# Copyright (c) 2026 DBVM (dbvm.com)
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# ubuntu24-compile.Dockerfile
FROM ubuntu:noble-20240423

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
        openjdk-21-jdk-headless \
        clang \
    && rm -rf /var/lib/apt/lists/*

# The build system is GCC-oriented. /usr/local/bin precedes /usr/bin in
# PATH, so plain symlinks make gcc/g++ resolve to Clang without any wrapper.
# The system GNU ld is kept for ABI compatibility with the target release.
RUN ln -sf /usr/bin/clang /usr/local/bin/gcc \
    && ln -sf /usr/bin/clang++ /usr/local/bin/g++

WORKDIR /dbvm
