#!/usr/bin/env bash

# Copyright (c) 2026 DBVM (dbvm.com)
# SPDX-License-Identifier: AGPL-3.0-or-later

# Collect built RPM/DEB packages into a flat release directory.
#
# Example:
#   ./pkg/native/release-bundle.sh --version 7.3.0
#
# Release defaults to 1.g<short-git-hash>; output defaults to
# release/<version>-<release>. Packages are taken from target/packages.

set -euo pipefail

#===============================================================================
#  Configuration
#===============================================================================

HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$HERE/../.." && pwd)

VERSION=
RELEASE=
OUTPUT=
FORCE=no
COPY_MODE=copy

#===============================================================================
#  Help
#===============================================================================

usage() {
    cat <<EOF
Usage: release-bundle.sh --version VERSION [options]

Options:
  --version VERSION   product version, for example 7.3.0
  --release RELEASE   package release; default: 1.g<short-git-hash>
  --output DIR        release directory; default: release/<version>-<release>
  --copy              copy packages into the release directory (default)
  --hardlink          hardlink packages instead of copying them
  --force             replace an existing release directory
  -h, --help          show this help
EOF
}

error_exit() {
    echo "release-bundle.sh: $*" >&2
    exit 1
}

#===============================================================================
#  Parse command line arguments
#===============================================================================

while [ "$#" -gt 0 ]; do
    case "$1" in
        --version)
            [ "$#" -ge 2 ] || error_exit "option $1 requires an argument"
            VERSION=$2
            shift 2
            ;;
        --release)
            [ "$#" -ge 2 ] || error_exit "option $1 requires an argument"
            RELEASE=$2
            shift 2
            ;;
        --output)
            [ "$#" -ge 2 ] || error_exit "option $1 requires an argument"
            OUTPUT=$2
            shift 2
            ;;
        --copy)
            COPY_MODE=copy
            shift
            ;;
        --hardlink)
            COPY_MODE=hardlink
            shift
            ;;
        --force)
            FORCE=yes
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            error_exit "unknown argument: $1"
            ;;
    esac
done

#===============================================================================
#  Validate arguments
#===============================================================================

[ -n "$VERSION" ] || error_exit "--version is required"

COMMIT=$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || true)
[ -n "$COMMIT" ] || COMMIT=unknown
[ -n "$RELEASE" ] || RELEASE="1.g${COMMIT}"

TAG="v${VERSION}-${RELEASE}"
[ -n "$OUTPUT" ] || OUTPUT="${ROOT}/release/${VERSION}-${RELEASE}"

if [ -e "$OUTPUT" ]; then
    [ "$FORCE" = yes ] || error_exit "release directory already exists: $OUTPUT (use --force)"
    [ "$OUTPUT" != "/" ] || error_exit "refusing to remove /"
    [ -f "$OUTPUT/MANIFEST.txt" ] || \
        error_exit "refusing to remove $OUTPUT: not a release directory"
    rm -rf "$OUTPUT"
fi

#===============================================================================
#  Main Execution Flow
#===============================================================================

mkdir -p "$OUTPUT"

packages=()
while IFS= read -r p; do
    packages+=("$p")
done < <(find "$ROOT/target/packages" -type f \( -name '*.rpm' -o -name '*.deb' \) 2>/dev/null | sort)

[ "${#packages[@]}" -gt 0 ] || \
    error_exit "no RPM/DEB packages found under $ROOT/target/packages"

declare -A seen=()
for p in "${packages[@]}"; do
    base=${p##*/}
    [ -z "${seen[$base]:-}" ] || error_exit "duplicate package basename: $base"
    seen[$base]=1
    case "$base" in
        *"$RELEASE"*) ;;
        *) error_exit "package does not contain release '$RELEASE': $base" ;;
    esac

    if [ "$COPY_MODE" = hardlink ]; then
        ln "$p" "$OUTPUT/$base" 2>/dev/null || cp -p "$p" "$OUTPUT/$base"
    else
        cp -p "$p" "$OUTPUT/$base"
    fi
done

for p in "${packages[@]}"; do
    base=${p##*/}
    (cd "$OUTPUT" && sha256sum "$base")
done > "$OUTPUT/SHA256SUMS"

target_dirs=()
declare -A target_seen=()
for p in "${packages[@]}"; do
    rel=${p#"$ROOT/target/packages/"}
    [[ "$rel" == */* ]] || continue
    dir=${rel%/*}
    [ -n "$dir" ] || continue
    [ -n "${target_seen[$dir]:-}" ] && continue
    target_seen[$dir]=1
    target_dirs+=("$dir")
done
if [ "${#target_dirs[@]}" -gt 0 ]; then
    IFS=$'\n' target_dirs=($(printf '%s\n' "${target_dirs[@]}" | sort))
    targets_csv=$(printf '%s\n' "${target_dirs[@]}" | paste -sd, -)
else
    targets_csv=
fi

components_text=$(
    for p in "${packages[@]}"; do
        base=${p##*/}
        printf '%s\n' "${base%%[-_]${VERSION}*}"
    done | sort -u | sed 's/^/`/;s/$/`/' | paste -sd, - | sed 's/,/, /g'
)

cat > "$OUTPUT/MANIFEST.txt" <<EOF
version=${VERSION}
release=${RELEASE}
commit=${COMMIT}
date=$(date +%F)
packages=${#packages[@]}
targets=${targets_csv}
EOF

cat > "$OUTPUT/RELEASE_NOTES.md" <<EOF
# DBVM ${VERSION}-${RELEASE}

- Commit: \`${COMMIT}\`
- Date: $(date +%F)
- Version: \`${VERSION}\`
- Release: \`${RELEASE}\`

## Packages

${#packages[@]} assets: ${components_text}.

## Verification

\`\`\`bash
sha256sum -c SHA256SUMS
\`\`\`
EOF

if [ -f "$HERE/release-upload.sh" ]; then
    install -m 0755 "$HERE/release-upload.sh" "$OUTPUT/release-upload.sh"
fi

(cd "$OUTPUT" && sha256sum -c SHA256SUMS >/dev/null)

echo "Release directory: $OUTPUT"
echo "Tag:              $TAG"
echo "Packages:         ${#packages[@]}"
echo "Checksums:        OK"
echo "Size:             $(du -sh "$OUTPUT" | awk '{print $1}')"
