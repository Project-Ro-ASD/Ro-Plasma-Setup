#!/usr/bin/env bash
# SPDX-FileCopyrightText: Project Ro-ASD
# SPDX-License-Identifier: GPL-2.0-or-later
# Every patch in packaging/fedora/plasma-setup.spec (Fedora's own, then Ro's) applies, in spec
# order, to the upstream tarball. Same strictness as rpmbuild %autosetup -p1 (fuzz 0).
# PLASMA_SETUP_SOURCE=<extracted upstream dir> skips the download.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
spec="$root/packaging/fedora/plasma-setup.spec"
version="$(awk '/^Version:/ {print $2}' "$spec")"

python3 "$root/tools/make-patches.py" --check

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
if [[ -n "${PLASMA_SETUP_SOURCE:-}" ]]; then
    mkdir -p "$work/src"
    cp -a "$PLASMA_SETUP_SOURCE/." "$work/src/"
else
    curl -fsSL -o "$work/src.tar.xz" "https://download.kde.org/stable/plasma/$version/plasma-setup-$version.tar.xz"
    tar -xf "$work/src.tar.xz" -C "$work"
    mv "$work/plasma-setup-$version" "$work/src"
fi

cd "$work/src"
# Patch files in spec order; Fedora's live in packaging/fedora, Ro's in patches/plasma-setup
for name in $(awk '/^Patch[0-9]+:/ {print $2}' "$spec"); do
    p="$root/packaging/fedora/$name"
    [[ -f "$p" ]] || p="$root/patches/plasma-setup/$name"
    echo "applying $name"
    patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f < "$p"
done
echo "all patches apply"
