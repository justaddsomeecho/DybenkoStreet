#!/bin/bash
# Refresh the two imported assets used by the real-time opening.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
out="$here/../../game/level1"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
"${PYTHON:-python3}" "$here/lettering.py" "$tmp"
"${NUMPY_PYTHON:-python3}" "$here/soundtrack.py" "$tmp"
cp "$tmp"/{cards.png,mix.wav} "$out/"
