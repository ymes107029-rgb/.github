#!/bin/bash
cd "$(dirname "$0")/.."
timeout 900 xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 tests/test_runner.tscn 2>&1 | grep -v -E "ALSA|audio|vsync|still in use|clear \(core|cleanup|_free_rids|ERR_CANT_OPEN|status < 0" 
