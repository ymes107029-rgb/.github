#!/bin/bash
# 用法: tools/shot.sh out.png [x y season hour weather]
cd "$(dirname "$0")/.."
timeout 180 xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 tests/shot.tscn -- "$@" 2>&1 | grep -E "ERROR|SCRIPT|at:|saved|WARNING: .*(res://)" | grep -v -E "ALSA|audio|vsync|vsync"
