# Copyright (c) 2026 DBVM (dbvm.com)
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# redos8-compile.Dockerfile
FROM registry.red-soft.ru/ubi8/ubi:8.0.3-260922-amd64

RUN dnf -y install \
        gcc \
        gcc-c++ \
        gdb \
        make \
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
        xz \
        findutils \
        file \
        binutils \
        which \
        diffutils \
        gettext \
        zlib-devel \
        libaio-devel \
        pkgconf-pkg-config \
        java-17-openjdk-devel \
        clang \
    && dnf clean all

# The build system is GCC-oriented. /usr/local/bin precedes /usr/bin in
# PATH, so plain symlinks make gcc/g++ resolve to Clang without any wrapper
# or extra driver flags.
RUN ln -sf /usr/bin/clang /usr/local/bin/gcc \
    && ln -sf /usr/bin/clang++ /usr/local/bin/g++

WORKDIR /dbvm
