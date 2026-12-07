#!/bin/bash

# Copyright (c) 2026 DBVM (dbvm.com)
# SPDX-License-Identifier: AGPL-3.0-or-later

# Create a native package root from an altipkg staging directory.
#
# The layout follows FHS while keeping ALTIBASE_HOME usable:
#   /usr/lib/dbvm/<series>/<component>   program tree
#   /etc/dbvm/<series>/<component>       configuration (symlinked as conf/)
#   /var/lib/dbvm/<series>/<component>   data (server only, created by package scripts)
#   /var/log/dbvm/<series>/<component>   logs (server only, created by package scripts)

set -euo pipefail

#===============================================================================
#  NATIVE PACKAGE STAGING
#===============================================================================

# Path definitions
readonly current_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly repository_dir="$(cd "${current_dir}/../.." && pwd)"

# Default values
# VERSION is the product version (MAJOR.MINOR.PATCH).
# RELEASE is the package build revision.
# SERIES is MAJOR.MINOR and is used in the install path.
component=""
root=""
dest=""
version=""
release=""
series=""
source_root="${repository_dir}"

#===============================================================================
# Functions
#===============================================================================

# Function to display help message
show_help() {
  echo "Usage: $0 --component server|client --root DIR --dest DIR"
  echo "       --version VERSION --release RELEASE --series SERIES"
  echo "       [--source-root DIR]"
  echo ""
  echo "Options:"
  echo "  --component server|client  Component to stage (required)"
  echo "  --root DIR                 altipkg staging directory (required)"
  echo "  --dest DIR                 Output package root (required)"
  echo "  --version VERSION          Product version MAJOR.MINOR.PATCH (required)"
  echo "  --release RELEASE          Package build revision (required)"
  echo "  --series SERIES            Install series MAJOR.MINOR (required)"
  echo "  --source-root DIR          Repository root (default: ${repository_dir})"
  echo "  -h, --help                 Show this help message and exit"
}

# Point a link at an absolute FHS path. The link itself lives inside the
# staging root, but its target is the final installed location. Absolute
# targets are intentional for /etc and /var: they do not depend on how deep
# the product home is nested.
link_absolute() {
  local target=$1
  local link=$2

  ln -s "${target}" "${link}"
}

#===============================================================================
# Parse command line arguments
#===============================================================================

while [ "$#" -gt 0 ]; do
  case "$1" in
    --component)
      [ "$#" -ge 2 ] || { echo "Error: Option $1 requires an argument" >&2; exit 1; }
      component=$2
      shift 2
      ;;
    --root)
      [ "$#" -ge 2 ] || { echo "Error: Option $1 requires an argument" >&2; exit 1; }
      root=$2
      shift 2
      ;;
    --dest)
      [ "$#" -ge 2 ] || { echo "Error: Option $1 requires an argument" >&2; exit 1; }
      dest=$2
      shift 2
      ;;
    --version)
      [ "$#" -ge 2 ] || { echo "Error: Option $1 requires an argument" >&2; exit 1; }
      version=$2
      shift 2
      ;;
    --release)
      [ "$#" -ge 2 ] || { echo "Error: Option $1 requires an argument" >&2; exit 1; }
      release=$2
      shift 2
      ;;
    --series)
      [ "$#" -ge 2 ] || { echo "Error: Option $1 requires an argument" >&2; exit 1; }
      series=$2
      shift 2
      ;;
    --source-root)
      [ "$#" -ge 2 ] || { echo "Error: Option $1 requires an argument" >&2; exit 1; }
      source_root=$2
      shift 2
      ;;
    -h|--help)
      show_help
      exit 0
      ;;
    -*)
      echo "Error: Illegal option $1" >&2
      show_help >&2
      exit 1
      ;;
    *)
      echo "Error: Unexpected argument(s) '$*'" >&2
      show_help >&2
      exit 1
      ;;
  esac
done

#===============================================================================
# Validation
#===============================================================================

[ -n "${component}" ] || { echo "Error: --component is required" >&2; exit 1; }
[ -n "${root}" ] || { echo "Error: --root is required" >&2; exit 1; }
[ "${dest}" != "/" ] || { echo "Error: refusing to use / as --dest" >&2; exit 1; }
dest="${dest%/}"
[ -n "${dest}" ] || { echo "Error: --dest is required" >&2; exit 1; }
case "${dest}" in
  /tmp|/var|/usr|/etc|/home|/opt|/run)
    echo "Error: refusing to use '${dest}' as --dest" >&2
    exit 1
    ;;
esac
[ -n "${version}" ] || { echo "Error: --version is required" >&2; exit 1; }
[ -n "${release}" ] || { echo "Error: --release is required" >&2; exit 1; }
[ -n "${series}" ] || { echo "Error: --series is required" >&2; exit 1; }
[ -d "${root}" ] || { echo "Error: Staging directory not found: ${root}" >&2; exit 1; }
[ "${dest}" != "${root}" ] || { echo "Error: --dest must differ from --root" >&2; exit 1; }

case "${component}" in
  server|client) ;;
  *) echo "Error: Unknown component '${component}'" >&2; exit 1 ;;
esac

#===============================================================================
# Staging
#===============================================================================

home_dir="/usr/lib/dbvm/${series}/${component}"
conf_dir="/etc/dbvm/${series}/${component}"

echo "==> Staging dbvm-${component}: VERSION=[${version}], RELEASE=[${release}], SERIES=[${series}]"

rm -rf "${dest}"
mkdir -p "${dest}${home_dir}" "${dest}${conf_dir}"

# The shared DBVM parents are accessible only to root and the dbvm group.
chmod 0750 \
    "${dest}/usr/lib/dbvm" \
    "${dest}/usr/lib/dbvm/${series}" \
    "${dest}/etc/dbvm" \
    "${dest}/etc/dbvm/${series}"

# Copy the product tree, but leave packaging-only and runtime-only entries
# out. Runtime directories are created with the correct ownership by the
# package scripts.
(
  cd "${root}"
  tar \
    --anchored \
    --exclude='./APatch' \
    --exclude='./report.txt' \
    --exclude='./install' \
    --exclude='./conf' \
    --exclude='./dbs' \
    --exclude='./logs' \
    --exclude='./trc' \
    --exclude='./xlogs' \
    --exclude='./arch_logs' \
    -cf - .
) | tar -C "${dest}${home_dir}" -xf -

# Keep 3rdparty/SmartSSD/libsdm.so. It is a PPC64 big-endian SmartSSD
# library, so x86_64 brp-strip cannot process it and logs a warning. The
# file is intentionally shipped; the warning is expected and harmless.
if [ -d "${root}/conf" ]; then
  cp -a "${root}/conf/." "${dest}${conf_dir}/"
fi

# Seed the DB Link configuration from the sample. ALTILINKER_ENABLE stays 0
# until the administrator configures the targets and enables it.
if [ -f "${dest}${conf_dir}/dblink.conf.sample" ] && \
   [ ! -e "${dest}${conf_dir}/dblink.conf" ]; then
  cp -p "${dest}${conf_dir}/dblink.conf.sample" \
     "${dest}${conf_dir}/dblink.conf"
fi

# make dist_client ships only aexport.properties.sample. isql expects
# conf/altibase.properties; provide the standard samples and a default.
if [ "${component}" = "client" ]; then
  server_conf="${source_root}/altipkgdir_server/conf"
  if [ -d "${server_conf}" ]; then
    for sample in altibase.properties.sample altibase_cli.ini.sample; do
      if [ -f "${server_conf}/${sample}" ]; then
        cp -a "${server_conf}/${sample}" "${dest}${conf_dir}/"
      fi
    done
    if [ -f "${dest}${conf_dir}/altibase.properties.sample" ] && \
       [ ! -e "${dest}${conf_dir}/altibase.properties" ]; then
      cp "${dest}${conf_dir}/altibase.properties.sample" \
         "${dest}${conf_dir}/altibase.properties"
    fi
  fi
fi

# The build marks bin/altibase setuid root. The service runs as dbvm and the
# server does not require elevated privileges, so remove the setuid bit here;
# the package scripts set the final ownership.
if [ "${component}" = "server" ] && [ -f "${dest}${home_dir}/bin/altibase" ]; then
  chmod 0755 "${dest}${home_dir}/bin/altibase"
fi

# Message catalogs and licenses are data files, not executables.
if [ -d "${dest}${home_dir}/global" ]; then
  find "${dest}${home_dir}/global" -type f -name '*.msg' \
    -exec chmod 0644 {} +
fi

# The dbvm group controls access to the installed tree. Keep it out of reach
# of other users; group members can run the tools and read configs and data.
chmod -R o-rwx "${dest}${home_dir}" "${dest}${conf_dir}"
chmod -R g-w "${dest}${home_dir}" "${dest}${conf_dir}"
chmod -R g+rX "${dest}${home_dir}" "${dest}${conf_dir}"

# JARs are data files. The build may mark them group-executable; normalize
# them to the regular-file mode used for the rest of the installed tree.
find "${dest}${home_dir}" "${dest}${conf_dir}" -type f -name '*.jar' \
    -exec chmod 0640 {} +

# ALTIBASE_HOME expects conf/ next to bin/ and lib/.
link_absolute "${conf_dir}" "${dest}${home_dir}/conf"

if [ "${component}" = "server" ]; then
  link_absolute "/var/lib/dbvm/${series}/server/dbs" \
    "${dest}${home_dir}/dbs"
  link_absolute "/var/lib/dbvm/${series}/server/xlogs" \
    "${dest}${home_dir}/xlogs"
  link_absolute "/var/lib/dbvm/${series}/server/arch_logs" \
    "${dest}${home_dir}/arch_logs"
  link_absolute "/var/log/dbvm/${series}/server/logs" \
    "${dest}${home_dir}/logs"
  link_absolute "/var/log/dbvm/${series}/server/trc" \
    "${dest}${home_dir}/trc"
fi

if [ "${component}" = "server" ]; then
  mkdir -p "${dest}/usr/lib/systemd/system" "${dest}/etc/profile.d"
  cat > "${dest}/usr/lib/systemd/system/dbvm.service" <<EOF
[Unit]
Description=DBVM Database Server
After=network.target

[Service]
# server start forks the database daemon and exits. No PID file is created,
# so let systemd identify the main process.
Type=forking
GuessMainPID=yes
User=dbvm
Group=dbvm
Environment=HOME=/home/dbvm
Environment=ALTIBASE_HOME=${home_dir}
Environment=LD_LIBRARY_PATH=${home_dir}/lib
EnvironmentFile=-/etc/dbvm/dbvm.env
WorkingDirectory=${home_dir}
ExecStart=${home_dir}/bin/server start
ExecStop=${home_dir}/bin/server stop
TimeoutStartSec=120
TimeoutStopSec=120
LimitNOFILE=65536
Restart=on-failure
RestartSec=5
# server stop shuts down altibase with status 255; it is a normal stop.
SuccessExitStatus=255

[Install]
WantedBy=multi-user.target
EOF

  cat > "${dest}/etc/profile.d/dbvm.sh" <<EOF
#!/bin/sh
# DBVM environment. Access is limited to members of the dbvm group.
if id -nG 2>/dev/null | grep -qw dbvm; then
    if [ -r /etc/dbvm/dbvm.env ]; then
        . /etc/dbvm/dbvm.env
    fi
    export ALTIBASE_HOME="${home_dir}"
    case ":\$LD_LIBRARY_PATH:" in
        *":\$ALTIBASE_HOME/lib:"*) ;;
        *) export LD_LIBRARY_PATH="\$ALTIBASE_HOME/lib\${LD_LIBRARY_PATH:+:\$LD_LIBRARY_PATH}" ;;
    esac
    case ":\$PATH:" in
        *":\$ALTIBASE_HOME/bin:"*) ;;
        *) export PATH="\$ALTIBASE_HOME/bin:\$PATH" ;;
    esac
fi
EOF
  chmod 0644 "${dest}/etc/profile.d/dbvm.sh"

  mkdir -p "${dest}/etc/dbvm"
  cat > "${dest}/etc/dbvm/dbvm.env" <<'EOF'
# Optional environment for dbvm.service.
# DB links (altilinker) require Java 8 or newer. Set JAVA_HOME here if the
# service should see it; no JRE is bundled with DBVM.
# JAVA_HOME=/usr/lib/jvm/java-17-openjdk
EOF
else
  mkdir -p "${dest}/etc/profile.d"
  cat > "${dest}/etc/profile.d/dbvm-client.sh" <<EOF
#!/bin/sh
# DBVM client environment. Access is limited to members of the dbvm group.
_dbvm_set_home() {
    export ALTIBASE_HOME="\$1"
    case ":\$LD_LIBRARY_PATH:" in
        *":\$ALTIBASE_HOME/lib:"*) ;;
        *) export LD_LIBRARY_PATH="\$ALTIBASE_HOME/lib\${LD_LIBRARY_PATH:+:\$LD_LIBRARY_PATH}" ;;
    esac
    case ":\$PATH:" in
        *":\$ALTIBASE_HOME/bin:"*) ;;
        *) export PATH="\$ALTIBASE_HOME/bin:\$PATH" ;;
    esac
}

if id -nG 2>/dev/null | grep -qw dbvm; then
    if [ -d "/usr/lib/dbvm/${series}/server" ]; then
        _dbvm_set_home "/usr/lib/dbvm/${series}/server"
    elif [ -z "\${ALTIBASE_HOME:-}" ]; then
        _dbvm_set_home "${home_dir}"
    fi
fi

unset -f _dbvm_set_home
EOF
  chmod 0644 "${dest}/etc/profile.d/dbvm-client.sh"
fi

doc_dir="${dest}/usr/share/doc/dbvm-${component}"
mkdir -p "${doc_dir}"
cat > "${doc_dir}/VERSION" <<EOF
NAME=dbvm-${component}
VERSION=${version}
RELEASE=${release}
SERIES=${series}
COMPONENT=${component}
EOF
if [ -f "${source_root}/COPYING.readme" ]; then
  cp "${source_root}/COPYING.readme" "${doc_dir}/"
fi
if [ "${component}" = "server" ] && [ -f "${source_root}/COPYING.GNU-AGPLv3" ]; then
  cp "${source_root}/COPYING.GNU-AGPLv3" "${doc_dir}/"
fi
if [ "${component}" = "client" ] && [ -f "${source_root}/COPYING.GNU-LGPLv3" ]; then
  cp "${source_root}/COPYING.GNU-LGPLv3" "${doc_dir}/"
fi

find "${doc_dir}" -maxdepth 1 -type f -name 'COPYING.*' \
  -exec chmod 0644 {} +

#===============================================================================
# Main Execution Flow
#===============================================================================

echo "==> Package root prepared: ${dest}"
