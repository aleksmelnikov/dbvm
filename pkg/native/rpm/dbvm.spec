# Copyright (c) 2026 DBVM (dbvm.com)
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# The License tag below describes the binary package; the scriptlets are
# part of that package.

%{!?component:%global component server}
# Zero fallbacks: a direct rpmbuild without --define must not look like a
# valid release.
%{!?pkgversion:%global pkgversion 0}
%{!?pkgrelease:%global pkgrelease 0}
%{!?series:%global series 0}
%{!?pkgroot:%global pkgroot /tmp/dbvm-pkgroot}
%{!?filelist:%global filelist /tmp/dbvm-files.list}

# The fallbacks above only keep the spec parseable for direct rpmbuild/rpmlint
# checks. Normal builds get component, pkgversion, pkgrelease, series,
# pkgroot and filelist from package.sh via --define; a supplied --define
# wins because each macro is only set when it is still undefined.

# The binaries are prebuilt; do not generate debuginfo/debugsource packages.
%global debug_package %{nil}

# The tree contains byte-identical copies (apre/sesc, libapre_sl/libsesc_sl);
# do not create conflicting .build-id links for them.
%global _build_id_links none

%if "%{component}" == "server"
%global pkgname dbvm-server
%global pkglicense AGPL-3.0-or-later
%global pkgsummary DBVM database server
%global pkgdesc DBVM database server, utilities, libraries and samples.
%else
%global pkgname dbvm-client
%global pkglicense LGPL-3.0-or-later
%global pkgsummary DBVM database client
%global pkgdesc DBVM client utilities, libraries, headers and JDBC files.
%endif

Name:           %{pkgname}
Version:        %{pkgversion}
Release:        %{pkgrelease}%{?dist}
Summary:        %{pkgsummary}
License:        %{pkglicense}
URL:            https://dbvm.com/
BuildArch:      %{_arch}

# The packages create these accounts in %pre. Declare them as provided so
# RPM's automatic user/group dependencies are satisfied by the package itself.
%if "%{component}" == "server"
Provides:       user(dbvm)
Provides:       group(dbvm)
%endif
%if "%{component}" == "client"
Provides:       group(dbvm)
%endif

# OpenSSL is loaded at runtime via dlopen() as "libssl.so"/"libcrypto.so".
# The runtime package only ships the versioned sonames; the development
# package provides the unversioned symlinks the loader opens.
Requires:       openssl-devel
Requires:       shadow-utils

%if "%{component}" == "server"
BuildRequires:  systemd-rpm-macros
%{?systemd_requires}

# Recommends requires RPM 4.12+. Keep the spec parseable on RHEL/CentOS 7
# (RPM 4.11) while using the weak dependency on modern targets.
%if ! 0%{?rhel} || 0%{?rhel} >= 8
Recommends:     java-headless
%endif
%endif

%description
%{pkgdesc}

%prep
%build

# 3rdparty/SmartSSD/libsdm.so is a PPC64 big-endian blob. On x86_64,
# brp-strip cannot process it and logs a warning. The file is intentionally
# kept; the warning is expected and harmless.
%install
rm -rf "%{buildroot}"
mkdir -p "%{buildroot}"
cp -a "%{pkgroot}/%{component}/." "%{buildroot}/"

%if "%{component}" == "server"
%pre
getent group dbvm >/dev/null 2>&1 || groupadd dbvm

if ! getent passwd dbvm >/dev/null 2>&1; then
    useradd -m -d /home/dbvm -s /bin/bash -g dbvm -c "DBVM" dbvm
fi

dbvm_home=$(getent passwd dbvm | cut -d: -f6)
if [ "$dbvm_home" = "/home/dbvm" ]; then
    install -d -m 0750 -o dbvm -g dbvm /home/dbvm
    if [ ! -e /home/dbvm/.bashrc ]; then
        if [ -f /etc/skel/.bashrc ]; then
            cp /etc/skel/.bashrc /home/dbvm/.bashrc
        else
            : > /home/dbvm/.bashrc
        fi
        chown dbvm:dbvm /home/dbvm/.bashrc || :
    fi
    if ! grep -q '/etc/profile.d/dbvm.sh' /home/dbvm/.bashrc 2>/dev/null; then
        cat >> /home/dbvm/.bashrc <<'EOF'

# DBVM environment
if [ -f /etc/profile.d/dbvm.sh ]; then
    . /etc/profile.d/dbvm.sh
fi
EOF
        chown dbvm:dbvm /home/dbvm/.bashrc || :
    fi
fi

%post
install -d -m 0750 -o dbvm -g dbvm \
    /var/lib/dbvm \
    /var/lib/dbvm/%{series} \
    /var/lib/dbvm/%{series}/server \
    /var/lib/dbvm/%{series}/server/dbs \
    /var/lib/dbvm/%{series}/server/xlogs \
    /var/lib/dbvm/%{series}/server/arch_logs
install -d -m 0750 -o dbvm -g dbvm \
    /var/log/dbvm \
    /var/log/dbvm/%{series} \
    /var/log/dbvm/%{series}/server \
    /var/log/dbvm/%{series}/server/logs \
    /var/log/dbvm/%{series}/server/trc

conf=/etc/dbvm/%{series}/server
if [ ! -e "$conf/altibase.properties" ] && \
   [ ! -L "$conf/altibase.properties" ] && \
   [ -f "$conf/altibase.properties.sample" ]; then
    cp "$conf/altibase.properties.sample" "$conf/altibase.properties"
    chmod 0640 "$conf/altibase.properties" || :
    chown dbvm:dbvm "$conf/altibase.properties" || :
fi

chown -R dbvm:dbvm "/etc/dbvm/%{series}/server" || :

%systemd_post dbvm.service

echo "Run 'source /etc/profile.d/dbvm.sh' or re-login to update the environment."

%preun
%systemd_preun dbvm.service

%postun
%systemd_postun_with_restart dbvm.service
%endif

%if "%{component}" == "client"
%pre
getent group dbvm >/dev/null 2>&1 || groupadd dbvm

%post
echo "Run 'source /etc/profile.d/dbvm-client.sh' or re-login to update the environment."
%endif

%files -f %{filelist}
