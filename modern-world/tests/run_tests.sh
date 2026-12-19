#!/bin/bash
# 執行 MODERN WORLD 自動化測試（需要 Godot 4.4 與 xvfb；Windows 請直接以 Godot 開啟 scenes/tests/run_tests.tscn 執行）
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
xvfb-run -a -s "-screen 0 1280x720x24" $GODOT --path . --rendering-driver opengl3 scenes/tests/run_tests.tscn 2>&1 | grep -E "PASS|FAIL|TEST_DONE|SCRIPT ERROR|Parse Error"
echo "報告：tests/results/latest.txt"
