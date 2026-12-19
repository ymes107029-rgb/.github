#!/bin/bash
# 執行 MODERN WORLD 自動化測試。無畫面模式（--headless），不需要 GPU。
# 用法：GODOT=/path/to/godot tests/run_tests.sh
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
$GODOT --headless --path . scenes/tests/run_tests.tscn 2>&1 | grep -E "PASS|FAIL|TEST_DONE|SCRIPT ERROR|Parse Error"
echo "報告：tests/results/latest.txt"
