#!/bin/bash
# Render in an independent work directory. All scene edits happen in memory.
set -euo pipefail
if [[ $# -gt 1 || ( $# -eq 1 && $1 != --check ) ]]; then
    echo "Usage: $0 [--check]" >&2
    exit 2
fi
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)
export DYB_FILM="${DYB_FILM:-$(mktemp -d "${TMPDIR:-/tmp}/dybenko-film.XXXXXXXX")}"
mkdir -p "$DYB_FILM/frames"
DYB_FILM=$(cd "$DYB_FILM" && pwd)
echo "Working directory $DYB_FILM"
cd "$root"

# Prefer the native tools. The workstation also has Godot, the C headers
# and a NumPy interpreter installed as parts of system Flatpaks.
flatpak=/var/lib/flatpak
shopt -s nullglob
godot=${GODOT:-godot}
python=${PYTHON:-python3}
numpy_python=${NUMPY_PYTHON:-$python}
godot_libs=${LD_LIBRARY_PATH:-}
if [[ -z ${GODOT:-} ]] && ! command -v godot >/dev/null; then
    candidate="$flatpak/app/org.godotengine.Godot/current/active/files/bin/godot-bin"
    if [[ -x $candidate ]]; then
        godot=$candidate
        libdir="$DYB_FILM/engine-libs"
        mkdir -p "$libdir"
        for lib in "$flatpak"/runtime/org.freedesktop.Platform/x86_64/*/active/files/lib/x86_64-linux-gnu/libtheora*.so.*; do
            ln -sfn "$lib" "$libdir/"
        done
        godot_libs="$libdir${godot_libs:+:$godot_libs}"
    fi
fi
if [[ -z ${NUMPY_PYTHON:-} ]] && ! "$numpy_python" -c 'import numpy' 2>/dev/null; then
    for candidate in "$flatpak"/app/org.blender.Blender/current/active/files/blender/*/python/bin/python3.*; do
        if "$candidate" -c 'import numpy' 2>/dev/null; then
            numpy_python=$candidate
            break
        fi
    done
fi
include=()
if [[ ! -e /usr/include/epoxy/egl.h ]]; then
    for sdk in "$flatpak"/runtime/org.freedesktop.Sdk/x86_64/*/active/files/include; do
        [[ -e "$sdk/epoxy/egl.h" ]] || continue
        mkdir -p "$DYB_FILM/headers"
        for part in epoxy EGL KHR GL; do
            ln -sfn "$sdk/$part" "$DYB_FILM/headers/$part"
        done
        include=(-I"$DYB_FILM/headers")
        break
    done
fi
"${CC:-cc}" -std=gnu11 -O3 -Wall "${include[@]}" "$here/offscreen.c" -o "$DYB_FILM/offscreen" \
    -l:libepoxy.so.0 -ljpeg -lm
(
    cd game
    LD_LIBRARY_PATH="$godot_libs" XDG_DATA_HOME="$DYB_FILM/data" \
        XDG_CONFIG_HOME="$DYB_FILM/config" XDG_CACHE_HOME="$DYB_FILM/cache" \
        "$godot" --headless --script ../tools/level1/capture.gd
)
"$python" "$here/lettering.py" "$DYB_FILM"
"$python" "$here/shaders.py" "$DYB_FILM"
"$numpy_python" "$here/soundtrack.py" "$DYB_FILM"
(
    cd "$DYB_FILM"
    if [[ ${1:-} = --check ]]; then
        mkdir -p samples
        ./offscreen 2880 1332 samples/shot 0 936 24
    else
        ./offscreen 2880 1332 frames/shot
    fi
)
if [[ ${1:-} != --check ]]; then
    "$here/encode.sh" "$root"
fi
