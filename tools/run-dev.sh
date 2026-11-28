#!/usr/bin/env bash
# Runs the development build of Catavan (not installed).
#
# An installed Catavan finds its data files (transcoding profiles, encoding
# profiles, render presets...) in <datadir>/catavan. The development build is
# never installed, so this script links those files from the source tree into
# <build>/devdata/catavan and puts that folder first in XDG_DATA_DIRS.
#
# Usage: tools/run-dev.sh [build dir] [catavan arguments...]
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/src/kdenlive-26.08.2/data"
BUILD="${1:-/mnt/A400/DevCaches/kdenlive-vegas/build/catavan-tests}"
shift || true

DATA="$BUILD/devdata/catavan"
mkdir -p "$DATA/export"
for f in meta_magiclantern.png encodingprofiles.rc externalproxies.rc kdenliveeffectscategory.rc \
         kdenlivetranscodingrc slideanimations.rc clipjobsettings.rc; do
    ln -sfn "$SRC/$f" "$DATA/$f"
done
ln -sfn "$SRC/profiles.xml" "$DATA/export/profiles.xml"

export XDG_DATA_DIRS="$BUILD/devdata:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
exec "$BUILD/bin/catavan" "$@"
