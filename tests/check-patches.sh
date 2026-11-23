#!/usr/bin/env bash
# SPDX-FileCopyrightText: Project Ro-ASD
# SPDX-License-Identifier: GPL-2.0-or-later
# Check that all plasma-setup patches apply cleanly to upstream source.

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PATCHES_DIR="${ROOT_DIR}/patches/plasma-setup"
TOOLS_DIR="${ROOT_DIR}/tools"
VERSION="6.8.2"
TARBALL_URL="https://download.kde.org/stable/plasma/6.8.2/plasma-setup-6.8.2.tar.xz"
TARBALL_NAME="plasma-setup-${VERSION}.tar.xz"

# First, run the patch currency check
echo "Running patch currency check..."
python3 "${TOOLS_DIR}/make-patches.py" --check
echo "Patch currency check passed."

# Determine source directory
if [[ -n "${PLASMA_SETUP_SOURCE:-}" ]]; then
    SRC_DIR="${PLASMA_SETUP_SOURCE}"
    echo "Using provided source directory: ${SRC_DIR}"
    if [[ ! -d "${SRC_DIR}" ]]; then
        echo "ERROR: PLASMA_SETUP_SOURCE directory does not exist: ${SRC_DIR}" >&2
        exit 1
    fi
else
    # Download and extract to a temporary directory
    TMP_DIR="$(mktemp -d)"
    trap 'rm -rf "${TMP_DIR}"' EXIT
    echo "Downloading ${TARBALL_URL}..."
    curl -fsSL -o "${TMP_DIR}/${TARBALL_NAME}" "${TARBALL_URL}"
    echo "Extracting..."
    tar -xf "${TMP_DIR}/${TARBALL_NAME}" -C "${TMP_DIR}"
    SRC_DIR="${TMP_DIR}/plasma-setup-${VERSION}"
    echo "Using temporary source directory: ${SRC_DIR}"
fi

# Create a working copy to apply patches
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "${WORK_DIR}"' EXIT
cp -a "${SRC_DIR}/." "${WORK_DIR}/"

# Apply patches in order
cd "${WORK_DIR}"
for patch in "${PATCHES_DIR}"/*.patch; do
    [[ -f "${patch}" ]] || continue
    echo "Applying $(basename "${patch}")..."
    patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f < "${patch}"
done

echo "all patches apply"