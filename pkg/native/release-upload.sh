#!/usr/bin/env bash

# Copyright (c) 2026 DBVM (dbvm.com)
# SPDX-License-Identifier: AGPL-3.0-or-later

# Upload a DBVM package release to GitHub and SourceCraft.
#
# The release directory must contain:
#   *.rpm, *.deb, SHA256SUMS, RELEASE_NOTES.md, MANIFEST.txt
#
# Default is dry-run. Pass --apply to upload.

set -euo pipefail

#===============================================================================
#  Configuration
#===============================================================================

DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO_ROOT=${DBVM_REPO_ROOT:-}
if [ -z "$REPO_ROOT" ]; then
    REPO_ROOT=$(git -C "$DIR" rev-parse --show-toplevel 2>/dev/null || true)
fi
if [ -z "$REPO_ROOT" ]; then
    REPO_ROOT=$(CDPATH= cd -- "$DIR/../.." && pwd)
fi
MANIFEST="$DIR/MANIFEST.txt"
NOTES="$DIR/RELEASE_NOTES.md"

GH_REPO=${GH_REPO:-aleksmelnikov/dbvm}
SC_REPO=${SC_REPO:-dbvmcom/dbvm}
GH_REMOTE=${GH_REMOTE:-github}
SC_REMOTE=${SC_REMOTE:-origin}

APPLY=0
TARGETS=()

#===============================================================================
#  Help
#===============================================================================

usage() {
    cat <<EOF
Usage: release-upload.sh [--github] [--sourcecraft] [--all] [--apply]

Options:
  --github       upload to GitHub
  --sourcecraft  upload to SourceCraft
  --all          upload to both (default)
  --apply        perform the upload; default is dry-run
  --dry-run      only print the upload commands
  -h, --help     show this help

Environment:
  GH_REPO, SC_REPO       repository names
  GH_REMOTE, SC_REMOTE   git remotes used for tag checks
  DBVM_REPO_ROOT         repository root for tag checks
EOF
}

error_exit() {
    echo "release-upload.sh: $*" >&2
    exit 1
}

read_manifest() {
    local key=$1
    awk -F= -v key="$key" \
        '$1 == key { print substr($0, index($0, "=") + 1); exit }' "$MANIFEST"
}

add_target() {
    local target=$1
    local existing
    for existing in ${TARGETS[@]+"${TARGETS[@]}"}; do
        [ "$existing" = "$target" ] && return 0
    done
    TARGETS+=("$target")
}

tag_exists_local() {
    git -C "$REPO_ROOT" rev-parse -q --verify "refs/tags/$tag" >/dev/null 2>&1
}

tag_exists_remote() {
    local remote=$1
    git -C "$REPO_ROOT" ls-remote --tags "$remote" "refs/tags/$tag" 2>/dev/null | grep -q .
}

#===============================================================================
#  Parse command line arguments
#===============================================================================

while [ "$#" -gt 0 ]; do
    case "$1" in
        --apply)
            APPLY=1
            ;;
        --dry-run)
            APPLY=0
            ;;
        --github)
            add_target github
            ;;
        --sourcecraft)
            add_target sourcecraft
            ;;
        --all)
            add_target github
            add_target sourcecraft
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            error_exit "unknown argument: $1"
            ;;
    esac
    shift
done

[ "${#TARGETS[@]}" -gt 0 ] || {
    add_target github
    add_target sourcecraft
}

#===============================================================================
#  Validate release directory
#===============================================================================

[ -f "$MANIFEST" ] || error_exit "missing $MANIFEST"
[ -f "$NOTES" ] || error_exit "missing $NOTES"

version=$(read_manifest version)
release=$(read_manifest release)
commit=$(read_manifest commit)

[ -n "$version" ] || error_exit "missing version in $MANIFEST"
[ -n "$release" ] || error_exit "missing release in $MANIFEST"
[ -n "$commit" ] || error_exit "missing commit in $MANIFEST"

tag="v${version}-${release}"
title="DBVM ${version}-${release}"

files=()
for f in "$DIR"/*.rpm "$DIR"/*.deb; do
    [ -e "$f" ] && files+=("$f")
done
files+=("$DIR/SHA256SUMS")

[ "${#files[@]}" -gt 1 ] || error_exit "no packages found in $DIR"

echo "Release: $tag"
echo "Commit:  $commit"
echo "Assets:  ${#files[@]}"
echo "Targets: ${TARGETS[*]}"
echo

echo "Verifying SHA256SUMS..."
(cd "$DIR" && sha256sum -c SHA256SUMS >/dev/null)
echo "Checksums OK."
echo

max_size=0
for f in "${files[@]}"; do
    size=$(stat -c %s "$f")
    [ "$size" -gt "$max_size" ] && max_size=$size
done
echo "Largest asset: $((max_size / 1024 / 1024)) MB"
echo

if [ "$APPLY" = 1 ]; then
    git -C "$REPO_ROOT" rev-parse --git-dir >/dev/null 2>&1 || \
        error_exit "$REPO_ROOT is not a git work tree; set DBVM_REPO_ROOT"
    tag_exists_local || \
        error_exit "tag $tag is missing locally; create it at $commit and push it first"
else
    tag_exists_local || \
        echo "WARNING: tag $tag is not present locally; --apply will fail until it is created." >&2
fi

#===============================================================================
#  Upload helpers
#===============================================================================

show() {
    printf '%q ' "$@"
    printf '\n'
}

run() {
    if [ "$APPLY" = 1 ]; then
        "$@"
    else
        printf 'DRY-RUN: '
        show "$@"
    fi
}

check_remote_tag() {
    local remote=$1
    tag_exists_remote "$remote" || \
        error_exit "tag $tag is not pushed to '$remote'; run: git -C $REPO_ROOT push $remote refs/tags/$tag"
}

#===============================================================================
#  Main Execution Flow
#===============================================================================

for target in "${TARGETS[@]}"; do
    case "$target" in
        github)
            echo "=== GitHub: $GH_REPO ==="
            if [ "$APPLY" = 1 ] && ! command -v gh >/dev/null 2>&1; then
                error_exit "gh is not installed"
            fi
            if [ "$APPLY" = 1 ]; then
                check_remote_tag "$GH_REMOTE"
                for f in "${files[@]}"; do
                    size=$(stat -c %s "$f")
                    if [ "$size" -gt $((2 * 1024 * 1024 * 1024)) ]; then
                        error_exit "file exceeds GitHub's 2 GB per-asset limit: $f"
                    fi
                done
            fi
            if command -v gh >/dev/null 2>&1 && \
               gh release view "$tag" --repo "$GH_REPO" >/dev/null 2>&1; then
                run gh release upload "$tag" "${files[@]}" \
                    --repo "$GH_REPO" --clobber
            else
                run gh release create "$tag" \
                    --repo "$GH_REPO" \
                    --title "$title" \
                    --notes-file "$NOTES" \
                    --verify-tag \
                    "${files[@]}"
            fi
            ;;
        sourcecraft)
            echo "=== SourceCraft: $SC_REPO ==="
            if [ "$APPLY" = 1 ] && ! command -v src >/dev/null 2>&1; then
                error_exit "src is not installed"
            fi
            if [ "$APPLY" = 1 ]; then
                check_remote_tag "$SC_REMOTE"
                for f in "${files[@]}"; do
                    size=$(stat -c %s "$f")
                    if [ "$size" -gt $((100 * 1024 * 1024)) ]; then
                        error_exit "file exceeds SourceCraft's 100 MB per-asset limit: $f"
                    fi
                done
            fi
            if command -v src >/dev/null 2>&1 && \
               src release get "$tag" -R "$SC_REPO" >/dev/null 2>&1; then
                for f in "${files[@]}"; do
                    run src release upload "$tag" "$f" -R "$SC_REPO"
                done
            else
                run src release create \
                    -R "$SC_REPO" \
                    --tag "$tag" \
                    --title "$title" \
                    --release-notes "$(cat "$NOTES")" \
                    --publish
                for f in "${files[@]}"; do
                    run src release upload "$tag" "$f" -R "$SC_REPO"
                done
            fi
            ;;
        *)
            error_exit "unknown target: $target"
            ;;
    esac
    echo
done

if [ "$APPLY" = 0 ]; then
    echo "Dry-run complete. Re-run with --apply to upload."
fi
