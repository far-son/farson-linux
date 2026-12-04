#!/usr/bin/env bash
set -Eeuo pipefail
if [[ $# -ne 1 || ( "$1" != "terminal" && "$1" != "desktop" ) ]]; then
    echo "Usage: $0 terminal|desktop" >&2
    exit 2
fi
for cmd in lb sha256sum; do
    command -v "$cmd" >/dev/null 2>&1 || {
        echo "[ERROR] Required command '$cmd' is missing. Install live-build and coreutils." >&2
        exit 1
    }
done
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
cd "$ROOT/build/$1"
echo "[INFO] Building Farson $1 from: $PWD"
sudo lb build
shopt -s nullglob
isos=( *.iso )
if (( ${#isos[@]} == 0 )); then
    echo "[ERROR] Build returned but no ISO was found in $PWD." >&2
    exit 1
fi
for iso in "${isos[@]}"; do
    ls -lh "$iso"
    sha256sum "$iso"
done
