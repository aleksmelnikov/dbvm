#!/bin/bash

# Copyright (c) 2026 DBVM (dbvm.com)
# SPDX-License-Identifier: AGPL-3.0-or-later

# Create native RPM/DEB packages from altipkg staging directories.
#
# This is the native package builder used for all RPM/DEB packaging tasks.
# Release builds invoke it through pkg/native/docker/docker_package.sh
# (including through release_packages.sh) inside the target distro container.
# It can also be invoked directly on a matching target host; release packages
# must use the target distro toolchain and package metadata. The default
# staging roots are altipkgdir_server and altipkgdir_client in the repository
# root.
#
# Host examples (the host and staging must match the target distro):
#   ./pkg/native/package.sh --format rpm --version 7.3.0 --release 1 \
#       --rpm-dist el9 --packages-dir target/packages/rpm/el9
#   ./pkg/native/package.sh --format deb --version 7.3.0 --release 1 \
#       --deb-dist deb12 --packages-dir target/packages/deb/debian12

set -euo pipefail

#===============================================================================
#  NATIVE PACKAGES (RPM/DEB)
#===============================================================================

# Path definitions
# current_dir is pkg/native; repository_dir is the source tree root.
readonly current_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly repository_dir="$(cd "${current_dir}/../.." && pwd)"

# Default values
# Package format and staging directories. The staging paths match the
# directories produced by make dist_server and make dist_client.
format="all"
source_root="${repository_dir}"
server_root="${repository_dir}/altipkgdir_server"
client_root="${repository_dir}/altipkgdir_client"
packages_dir="${repository_dir}/target/packages"

# Package versioning:
#
#   version - upstream product version, exactly MAJOR.MINOR.PATCH.
#             Example: 7.3.0
#   release - package build revision, not the product release.
#             Examples: 1, 2, 3, ...
#   series  - MAJOR.MINOR derived from version; used in install paths such
#             as /usr/lib/dbvm/7.3/... Example: 7.3
#
# RPM example:
#   dbvm-server-7.3.0-1.el9.x86_64.rpm
#   Version: 7.3.0
#   Release: 1.el9
#
# DEB example:
#   dbvm-server_7.3.0-1+deb12_amd64.deb
#   Version: 7.3.0-1+deb12
#                       (7.3.0 upstream + 1 Debian revision + deb12 tag)
#
# Bump version when the product changes. Bump release when only packaging
# changes (scripts, dependencies, paths, systemd, ownership) and the product
# version stays the same. Package managers compare version-release, so a
# rebuild without a release bump may not be seen as an upgrade.
version=""
release=""
rpm_dist=""
deb_dist=""

#===============================================================================
# Functions
#===============================================================================

# Function to display help message
show_help() {
  echo "Usage: $0 [options]"
  echo ""
  echo "Options:"
  echo "  -f, --format FORMAT      Package format: rpm, deb or all (default: all)"
  echo "  -s, --source-root DIR    Repository root (default: ${repository_dir})"
  echo "  -S, --server-root DIR    Server staging directory (default: ${repository_dir}/altipkgdir_server)"
  echo "  -C, --client-root DIR    Client staging directory (default: ${repository_dir}/altipkgdir_client)"
  echo "  -p, --packages-dir DIR   Directory for built packages (default: ${repository_dir}/target/packages)"
  echo "  -v, --version VERSION    Package version (required)"
  echo "  -r, --release RELEASE    Package release (required)"
  echo "      --rpm-dist DIST      RPM dist tag without dot, for example el9"
  echo "  -d, --deb-dist DIST      Debian release tag, for example deb12"
  echo "  -h, --help               Show this help message and exit"
  echo ""
  echo "Version: MAJOR.MINOR.PATCH (for example 7.3.0)."
  echo "Release: package build revision (for example 1), not the product release."
  echo ""
  echo "Example:"
  echo "  $0 --format rpm --version 7.3.0 --release 1 --rpm-dist el9"
  echo "  $0 --format deb --version 7.3.0 --release 1 --deb-dist deb12"
}

# Function to print an error and terminate the build
error_exit() {
  echo "Error: $*" >&2
  exit 1
}

#===============================================================================
# Parse command line arguments
#===============================================================================

# Parse long options used by the Docker wrapper and short options for local
# runs. Every option that takes a value checks that the value is present
# before shifting the argument list.
while [ "$#" -gt 0 ]; do
  case "$1" in
    -f|--format)
      [ "$#" -ge 2 ] || error_exit "Option $1 requires an argument"
      format=$2
      shift 2
      ;;
    -s|--source-root)
      [ "$#" -ge 2 ] || error_exit "Option $1 requires an argument"
      source_root=$2
      shift 2
      ;;
    -S|--server-root)
      [ "$#" -ge 2 ] || error_exit "Option $1 requires an argument"
      server_root=$2
      shift 2
      ;;
    -C|--client-root)
      [ "$#" -ge 2 ] || error_exit "Option $1 requires an argument"
      client_root=$2
      shift 2
      ;;
    -p|--packages-dir)
      [ "$#" -ge 2 ] || error_exit "Option $1 requires an argument"
      packages_dir=$2
      shift 2
      ;;
    -v|--version)
      [ "$#" -ge 2 ] || error_exit "Option $1 requires an argument"
      version=$2
      shift 2
      ;;
    -r|--release)
      [ "$#" -ge 2 ] || error_exit "Option $1 requires an argument"
      release=$2
      shift 2
      ;;
    --rpm-dist)
      [ "$#" -ge 2 ] || error_exit "Option $1 requires an argument"
      rpm_dist=$2
      shift 2
      ;;
    -d|--deb-dist)
      [ "$#" -ge 2 ] || error_exit "Option $1 requires an argument"
      deb_dist=$2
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

# Validate the format before staging. Both staging directories have defaults;
# their existence is checked below.
case "${format}" in
  rpm|deb|all) ;;
  *) error_exit "Invalid format '${format}'. Use 'rpm', 'deb' or 'all'." ;;
esac

[ -n "${version}" ] || error_exit "--version is required"
[ -n "${release}" ] || error_exit "--release is required"

if [ -n "${rpm_dist}" ] && ! [[ "${rpm_dist}" =~ ^[A-Za-z0-9][A-Za-z0-9.-]*$ ]]; then
  error_exit "Invalid RPM dist tag '${rpm_dist}'."
fi

if [ -n "${deb_dist}" ] && ! [[ "${deb_dist}" =~ ^[A-Za-z0-9][A-Za-z0-9.-]*$ ]]; then
  error_exit "Invalid Debian release tag '${deb_dist}'."
fi

if ! [[ "${version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  error_exit "Invalid version '${version}'. Expected MAJOR.MINOR.PATCH."
fi

# The install series is MAJOR.MINOR from the product version: 7.3.0 -> 7.3.
series="${version%.*}"

deb_version="${version}-${release}"
if [ -n "${deb_dist}" ]; then
  deb_version="${deb_version}+${deb_dist}"
fi

[ -d "${server_root}" ] || error_exit "Server staging directory not found: ${server_root}"
[ -d "${client_root}" ] || error_exit "Client staging directory not found: ${client_root}"

# Fail before the heavy staging step if the requested package tool is absent.
if [ "${format}" = "rpm" ] || [ "${format}" = "all" ]; then
  command -v rpmbuild >/dev/null 2>&1 || error_exit "rpmbuild not found"
fi
if [ "${format}" = "deb" ] || [ "${format}" = "all" ]; then
  command -v dpkg-deb >/dev/null 2>&1 || error_exit "dpkg-deb not found"
fi

# Map Linux uname -m to the architecture names used by RPM and DEB.
uname_arch=$(uname -m)
case "${uname_arch}" in
  x86_64|amd64)
    rpm_arch="x86_64"
    deb_arch="amd64"
    ;;
  aarch64|arm64)
    rpm_arch="aarch64"
    deb_arch="arm64"
    ;;
  ppc64le)
    rpm_arch="ppc64le"
    deb_arch="ppc64el"
    ;;
  *)
    rpm_arch="${uname_arch}"
    deb_arch="${uname_arch}"
    ;;
esac

mkdir -p "${packages_dir}"

# Per-run working tree for staging, file manifests and DEB metadata. The trap
# removes it even if the build fails.
work_root=$(mktemp -d "${TMPDIR:-/tmp}/dbvm-pkg.XXXXXX")
pkgroot="${work_root}/pkgroot"

cleanup() {
  rm -rf "${work_root}"
}
trap cleanup EXIT

#===============================================================================
# Package functions
#===============================================================================

# Create one RPM component. The staged tree is already complete; rpmbuild only
# packs it into an RPM and runs the usual RPM post-processing.
package_rpm() {
  local component=$1
  local package="dbvm-${component}"
  local root="${pkgroot}/${component}"
  local files="${work_root}/files-${component}.list"
  local topdir="${work_root}/rpm-${component}"

  echo "==> Building ${package} RPM..."

  mkdir -p "${topdir}"/{BUILD,BUILDROOT,RPMS,SOURCES,SPECS,SRPMS}

  # RPM needs an explicit file manifest. Generate it from the staged root so
  # new files from pkg.map are picked up automatically; %files -f consumes it.
  # Parent directories owned by the base filesystem are skipped, and files
  # under /etc are marked as %config(noreplace).
  : > "${files}"
  (
    cd "${root}"
    find . -print0 | while IFS= read -r -d '' path; do
      case "${path}" in
        ./usr|./usr/bin|./usr/lib|./usr/lib/systemd|./usr/lib/systemd/system|./usr/share|./usr/share/doc|./etc|./etc/profile.d)
          continue
          ;;
      esac

      rel=${path#./}
      mode=$(stat -c '%a' -- "${path}")
      owner=root
      group=root

      case "${component}:${rel}" in
        server:usr/lib/dbvm|server:usr/lib/dbvm/${series}|server:etc/dbvm|server:etc/dbvm/${series})
          group=dbvm
          ;;
        server:usr/lib/dbvm/${series}/server)
          owner=dbvm
          group=dbvm
          ;;
        server:usr/lib/dbvm/${series}/server/*)
          group=dbvm
          ;;
        server:etc/dbvm/${series}/server|server:etc/dbvm/${series}/server/*)
          owner=dbvm
          group=dbvm
          ;;
        client:usr/lib/dbvm|client:usr/lib/dbvm/${series}|client:etc/dbvm|client:etc/dbvm/${series})
          group=dbvm
          ;;
        client:usr/lib/dbvm/${series}/client|client:usr/lib/dbvm/${series}/client/*)
          group=dbvm
          ;;
        client:etc/dbvm/${series}/client|client:etc/dbvm/${series}/client/*)
          group=dbvm
          ;;
      esac

      attr="%attr(${mode},${owner},${group})"
      if [ -L "${path}" ]; then
        echo "${attr} /${rel}"
      elif [ -d "${path}" ]; then
        echo "%dir ${attr} /${rel}"
      elif [ "${rel#etc/}" != "${rel}" ]; then
        echo "%config(noreplace) ${attr} /${rel}"
      else
        echo "${attr} /${rel}"
      fi
    done
  ) | sort -u > "${files}"

  # component, version and series are expanded by rpm/dbvm.spec.
  local -a rpmbuild_args=(
    -bb "${current_dir}/rpm/dbvm.spec"
    --define "_topdir ${topdir}"
    --define "__strip ${current_dir}/rpm/dbvm-strip"
    --define "component ${component}"
    --define "pkgversion ${version}"
    --define "pkgrelease ${release}"
    --define "series ${series}"
    --define "pkgroot ${pkgroot}"
    --define "filelist ${files}"
    --target "${rpm_arch}"
  )
  if [ -n "${rpm_dist}" ]; then
    rpmbuild_args+=(--define "dist .${rpm_dist}")
  fi
  rpmbuild "${rpmbuild_args[@]}"

  # Collect the binary RPMs and drop the temporary topdir.
  find "${topdir}/RPMS" -type f -name '*.rpm' -exec cp -f {} "${packages_dir}/" \;
  rm -rf "${topdir}"
}

# Create one DEB component. dpkg-deb packs the staged root directly; the
# DEBIAN directory carries control metadata and maintainer scripts.
package_deb() {
  local component=$1
  local package="dbvm-${component}"
  local root="${pkgroot}/${component}"
  local size depends recommends summary description
  local lib_dir="${root}/usr/lib/dbvm/${series}/${component}/lib"
  local shlibdeps_dir="${work_root}/shlibdeps-${component}"
  local elf_list="${work_root}/elfs-${component}.list"
  local deb="${packages_dir}/${package}_${deb_version}_${deb_arch}.deb"

  echo "==> Building ${package} DEB..."

  # Installed-Size is expressed in KiB. Exclude the DEBIAN metadata directory
  # in case it was left by a previous build.
  size=$(du -sk --exclude=DEBIAN "${root}" | awk '{print $1}')

  recommends=""
  if [ "${component}" = "server" ]; then
    recommends="Recommends: default-jre-headless"
    summary="DBVM database server"
    description="DBVM database server, utilities, libraries and samples."
  else
    summary="DBVM database client"
    description="DBVM client utilities, libraries, headers and JDBC files."
  fi

  # Debian dependencies are generated by the standard dpkg-shlibdeps tool
  # from the ELF objects and the distribution's shlibs/symbols data. Private
  # DBVM libraries are found with -l and have no shlibs entry, so
  # --ignore-missing-info skips them: they ship in the same package.
  mkdir -p "${shlibdeps_dir}/debian"
  cat > "${shlibdeps_dir}/debian/control" <<EOF
Source: ${package}
Section: database
Priority: optional
Maintainer: DBVM <support@dbvm.com>
Standards-Version: 4.6.2

Package: ${package}
Architecture: ${deb_arch}
Depends: \${shlibs:Depends}
Description: ${summary}
EOF

  # libsdm.so is a PPC64 big-endian blob kept intentionally for SmartSSD
  # support. dpkg-shlibdeps cannot resolve its foreign-architecture
  # dependencies, so it must not be analyzed.
  find "${root}" -type f \( -perm -u+x -o -name '*.so*' \) \
    ! -path '*/3rdparty/SmartSSD/libsdm.so' -print0 |
    xargs -0 -r file | sed -n 's/: *ELF .*//p' > "${elf_list}"

  [ -s "${elf_list}" ] || {
    echo "package.sh: no ELF files found in ${root}" >&2
    exit 1
  }

  depends=$(
    cd "${shlibdeps_dir}" && \
    dpkg-shlibdeps -O --ignore-missing-info -l"${lib_dir}" \
      $(cat "${elf_list}") 2>"${shlibdeps_dir}/shlibdeps.log" |
      sed -n 's/^shlibs:Depends=//p'
  ) || {
    cat "${shlibdeps_dir}/shlibdeps.log" >&2
    exit 1
  }

  [ -n "${depends}" ] || {
    cat "${shlibdeps_dir}/shlibdeps.log" >&2
    echo "package.sh: dpkg-shlibdeps produced no dependencies" >&2
    exit 1
  }

  # OpenSSL is loaded at runtime via dlopen() as "libssl.so"/"libcrypto.so".
  # The runtime package only ships the versioned sonames; the development
  # package provides the unversioned symlinks the loader opens.
  case ",${depends}," in
    *,libssl-dev,*) ;;
    *) depends="${depends}, libssl-dev" ;;
  esac

  # Generate the DEBIAN/control file from the template.
  mkdir -p "${root}/DEBIAN"
  sed \
    -e "s|@PACKAGE@|${package}|g" \
    -e "s|@DEB_VERSION@|${deb_version}|g" \
    -e "s|@ARCH@|${deb_arch}|g" \
    -e "s|@SIZE@|${size}|g" \
    -e "s|@DEPENDS@|${depends}|g" \
    -e "s|@SUMMARY@|${summary}|g" \
    -e "s|@DESCRIPTION@|${description}|g" \
    "${current_dir}/deb/control.in" > "${root}/DEBIAN/control"

  # Recommends is optional. Replace the placeholder with a real field or
  # remove the line entirely so control never contains an empty stanza.
  if [ -n "${recommends}" ]; then
    sed -i "s|@RECOMMENDS@|${recommends}|" "${root}/DEBIAN/control"
  else
    sed -i '/@RECOMMENDS@/d' "${root}/DEBIAN/control"
  fi

  # The server needs user creation, service shutdown and cleanup scripts.
  if [ "${component}" = "server" ]; then
    for script in postinst prerm postrm; do
      sed -e "s|@SERIES@|${series}|g" \
        "${current_dir}/deb/${script}.server" > "${root}/DEBIAN/${script}"
      chmod 0755 "${root}/DEBIAN/${script}"
    done
  else
    sed -e "s|@SERIES@|${series}|g" \
      "${current_dir}/deb/postinst.client" > "${root}/DEBIAN/postinst"
    chmod 0755 "${root}/DEBIAN/postinst"
  fi

  # Debian conffiles are files under /etc that must survive upgrades.
  (
    cd "${root}"
    find etc -type f -printf '/%p\n' 2>/dev/null || true
  ) | sort -u > "${root}/DEBIAN/conffiles"
  [ -s "${root}/DEBIAN/conffiles" ] || rm -f "${root}/DEBIAN/conffiles"

  # Build the .deb with root-owned files, independent of the build user.
  dpkg-deb --build --root-owner-group "${root}" "${deb}"

  # Do not leave DEBIAN metadata inside the package root: it must never end
  # up in an RPM or in a later DEB run.
  rm -rf "${root}/DEBIAN"
}

# Stage one component and build the requested package formats.
package_component() {
  local component=$1
  local staging_root=$2
  local component_root="${pkgroot}/${component}"

  echo "==> Staging dbvm-${component}..."

  # stage.sh rewrites the altipkg tree into the FHS package root.
  rm -rf "${component_root}"
  "${current_dir}/stage.sh" \
    --component "${component}" \
    --root "${staging_root}" \
    --dest "${component_root}" \
    --version "${version}" \
    --release "${release}" \
    --series "${series}" \
    --source-root "${source_root}" >/dev/null

  # Create only the formats requested by --format.
  if [ "${format}" = "rpm" ] || [ "${format}" = "all" ]; then
    package_rpm "${component}"
  fi
  if [ "${format}" = "deb" ] || [ "${format}" = "all" ]; then
    package_deb "${component}"
  fi
}

#===============================================================================
# Main Execution Flow
#===============================================================================

# 1. Print build parameters.
echo "==> Building native packages: FORMAT=[${format}], VERSION=[${version}], SERIES=[${series}]"
echo "    PACKAGES_DIR=[${packages_dir}]"

# 2. Build server and client packages.
package_component "server" "${server_root}"
package_component "client" "${client_root}"

# 3. The end.
echo "==> Native packages written to: ${packages_dir}"
