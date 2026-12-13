#!/usr/bin/env bash
set -euo pipefail

IFS= read -r -d '' script_path < <(realpath -ez -- "${BASH_SOURCE[0]}")
REPO_ROOT=${script_path%/*}
# shellcheck source=lib/installer.sh
source "$REPO_ROOT/lib/installer.sh"
main uninstall "$@"
