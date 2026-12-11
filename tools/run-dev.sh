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

# BASH_SOURCE, not $0: run with ". tools/run-dev.sh", $0 is the shell (/bin/bash), and the data links went to /src.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$ROOT/src/kdenlive-26.08.2/data"
[ -f "$SRC/scripts/catavan-ai/transcribe.py" ] || { echo "run-dev.sh: Catavan sources not found in $ROOT" >&2; return 1 2>/dev/null || exit 1; }
BUILD="${1:-/mnt/A400/DevCaches/kdenlive-vegas/build/catavan-tests}"
shift || true

DATA="$BUILD/devdata/catavan"
mkdir -p "$DATA/export"
for f in meta_magiclantern.png encodingprofiles.rc externalproxies.rc kdenliveeffectscategory.rc \
         kdenlivetranscodingrc slideanimations.rc clipjobsettings.rc; do
    ln -sfn "$SRC/$f" "$DATA/$f"
done
ln -sfn "$SRC/profiles.xml" "$DATA/export/profiles.xml"
ln -sfn "$SRC/scripts" "$DATA/scripts"

# Effects, transitions, generators, titles and lumas are spread over several
# source folders and flattened at install time. Without them, adding a fade
# or any effect fails (and crashed before the guard in doAppendEffect). Run the
# install rules of just those folders into <build>/devprefix; cmake skips files
# that are up to date, so this is quick after the first run.
PREFIX="$BUILD/devprefix"
for d in effects transitions generators titles lumas; do
    cmake -DCMAKE_INSTALL_PREFIX="$PREFIX" -P "$BUILD/data/$d/cmake_install.cmake" >/dev/null
done

export XDG_DATA_DIRS="$BUILD/devdata:$PREFIX/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
exec "$BUILD/bin/catavan" "$@"
