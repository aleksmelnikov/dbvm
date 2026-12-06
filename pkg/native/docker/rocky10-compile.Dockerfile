# Copyright (c) 2026 DBVM (dbvm.com)
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# rocky10-compile.Dockerfile
FROM rockylinux/rockylinux:10.0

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
        java-21-openjdk-devel \
        clang \
    && dnf clean all

# The build system is GCC-oriented. /usr/local/bin precedes /usr/bin in
# PATH, so plain symlinks make gcc/g++ resolve to Clang without any wrapper
# or extra driver flags. Clang uses the GCC toolchain it finds in the image;
# the target packages are built inside Rocky, not on the Fedora host.
RUN ln -sf /usr/bin/clang /usr/local/bin/gcc \
    && ln -sf /usr/bin/clang++ /usr/local/bin/g++

WORKDIR /dbvm
