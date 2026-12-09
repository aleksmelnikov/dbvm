# Copyright (c) 2026 DBVM (dbvm.com)
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# demo.Dockerfile
#
# Build a DBVM demo container from native packages.
#
# DEB:
#   docker build -f pkg/native/docker/demo.Dockerfile \
#       --build-arg BASE_IMAGE=ubuntu:noble-20240423 \
#       --build-arg PACKAGES_DIR=target/packages/deb/ubuntu24 \
#       -t dbvm-demo:ubuntu24 .
#
# RPM:
#   docker build -f pkg/native/docker/demo.Dockerfile \
#       --build-arg BASE_IMAGE=rockylinux:9.0 \
#       --build-arg PACKAGES_DIR=target/packages/rpm/el9 \
#       --build-arg PACKAGE_FORMAT=rpm \
#       -t dbvm-demo:rocky9 .

ARG BASE_IMAGE=ubuntu:noble-20240423
FROM ${BASE_IMAGE}

ARG PACKAGES_DIR=target/packages/deb/ubuntu24
ARG PACKAGE_FORMAT=deb

COPY ${PACKAGES_DIR}/ /tmp/dbvm/

RUN if [ "${PACKAGE_FORMAT}" = "deb" ]; then \
        apt-get update \
        && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends /tmp/dbvm/*.deb default-jre-headless procps \
        && rm -rf /var/lib/apt/lists/*; \
    elif [ "${PACKAGE_FORMAT}" = "rpm" ]; then \
        dnf install -y /tmp/dbvm/*.rpm procps-ng \
        && { dnf install -y java-17-openjdk-headless \
             || dnf install -y java-11-openjdk-headless \
             || dnf install -y java-1.8.0-openjdk-headless; } \
        && dnf clean all; \
    else \
        echo "unsupported PACKAGE_FORMAT: ${PACKAGE_FORMAT}" >&2; \
        exit 1; \
    fi \
    && rm -rf /tmp/dbvm

# Compatibility with the reference demo image: tutorials use the altibase
# account and /home/altibase paths. The altibase account shares the dbvm UID,
# so both names address the same files and permissions.
RUN set -eux; \
    uid="$(id -u dbvm)"; \
    gid="$(id -g dbvm)"; \
    useradd -o -u "${uid}" -g "${gid}" -d /home/altibase -s /bin/bash -M altibase; \
    alt_line="$(getent passwd altibase)"; \
    awk -v alt="${alt_line}" '/^altibase:/{next} /^dbvm:/{print alt} {print}' /etc/passwd > /etc/passwd.new; \
    mv /etc/passwd.new /etc/passwd; \
    mkdir -p /home/altibase/backup_dir; \
    ln -s /usr/lib/dbvm/7.3/server /home/altibase/altibase_home; \
    java_home=""; \
    if command -v java >/dev/null 2>&1; then \
        java_home="$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")"; \
    fi; \
    { \
        echo 'export ALTIBASE_HOME=/home/altibase/altibase_home'; \
        echo 'export ALTIBASE_PORT_NO=20300'; \
        echo 'export ALTIBASE_NLS_USE=UTF8'; \
        echo 'export PATH="$ALTIBASE_HOME/bin:$PATH"'; \
        echo 'export LD_LIBRARY_PATH="$ALTIBASE_HOME/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"'; \
        if [ -n "${java_home}" ]; then echo "export JAVA_HOME=${java_home}"; fi; \
    } > /home/altibase/set_altibase.env; \
    printf '%s\n' '. /home/altibase/set_altibase.env' "PS1='altibase@\\h:\\w\\$ '" > /home/altibase/.bashrc; \
    chown -R "${uid}:${gid}" /home/altibase; \
    sed -i 's#/home/app/work/altibase/altibase_home#/home/altibase/altibase_home#g' /usr/lib/dbvm/7.3/server/conf/dblink.conf; \
    sed -i 's/^ALTILINKER_ENABLE[[:space:]]*=.*/ALTILINKER_ENABLE                       = 1/' /usr/lib/dbvm/7.3/server/conf/dblink.conf; \
    sed -i 's/^DBLINK_ENABLE[[:space:]]*=.*/DBLINK_ENABLE                        = 1   # 0: Disable, 1: Enable/' /usr/lib/dbvm/7.3/server/conf/altibase.properties; \
    sed -i 's/^AUTO_COMMIT[[:space:]]*=.*/AUTO_COMMIT                 = 0/' /usr/lib/dbvm/7.3/server/conf/altibase.properties

COPY pkg/native/docker/demo-entrypoint.sh /usr/local/bin/demo-entrypoint.sh
RUN chmod 0755 /usr/local/bin/demo-entrypoint.sh

EXPOSE 20300 30300 30310
ENTRYPOINT ["/usr/local/bin/demo-entrypoint.sh"]
