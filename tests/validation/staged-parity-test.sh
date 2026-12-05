#!/usr/bin/env bash
set -euo pipefail

# Staged package content parity.
#
# config/packages.chroot is the build's real input, and a staged package can
# disagree with the source tree that produces it even when both carry the same
# version number: the tree moves, the changelog does not, and the image keeps
# shipping the older payload. v0.3.0 is the recorded example (it shipped
# fluorine-desktop 0.17.0 while the tree carried 0.18.13). The check lives in
# staged-parity.py because expanding debian/install rules in shell is worse.
#
# The source checkouts are the same inputs cross-repository-test.sh uses: the
# sibling layout in CI, the workspace layout locally, or FLUORINE_SOURCE_ROOT.
# A missing checkout is reported as a skip, never as a pass.
#
# Nothing here boots an image, needs root, or touches the network.
#
# Run: bash tests/validation/staged-parity-test.sh

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)

command -v dpkg-deb >/dev/null 2>&1 || {
    printf 'SKIP  staged parity: dpkg-deb is not installed\n'
    exit 0
}
command -v python3 >/dev/null 2>&1 || {
    printf 'SKIP  staged parity: python3 is not installed\n'
    exit 0
}

exec python3 "${REPO}/tests/validation/staged-parity.py"
