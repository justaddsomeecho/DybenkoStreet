#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
G="${GODOT:-godot}"
(cd game && "$G" --headless --script ../tools/bake.gd)
cc -O3 -ffast-math tools/shadows.c -lm -o tools/shadows
tools/shadows
(cd game && "$G" --headless --script ../tools/pack.gd)
rm tools/scene.bin tools/depth.bin tools/shadows
