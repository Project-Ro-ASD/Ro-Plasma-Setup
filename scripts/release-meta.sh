#!/usr/bin/env bash
# Prints the RPM version and release of packaging/fedora/plasma-setup.spec and
# verifies that TAG is v<Version>-<Release without %{?dist}>.
# "dry-run" skips the tag check (workflow_dispatch builds without a release).
set -euo pipefail

TAG="${1:?usage: release-meta.sh TAG}"
SPEC="$(dirname "$0")/../packaging/fedora/plasma-setup.spec"

RPM_VERSION="$(awk '/^Version:/ { print $2; exit }' "$SPEC")"
RPM_RELEASE="$(awk '/^Release:/ { print $2; exit }' "$SPEC" | sed 's/%{?dist}//')"

echo "rpm_version=${RPM_VERSION}"
echo "rpm_release=${RPM_RELEASE}"

if [[ "$TAG" != "dry-run" && "$TAG" != "v${RPM_VERSION}-${RPM_RELEASE}" ]]; then
  echo "Tag ${TAG} does not match v${RPM_VERSION}-${RPM_RELEASE}" >&2
  exit 1
fi
