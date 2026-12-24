#!/usr/bin/env bash
# 重建成品：需要 node、playwright(chromium)、ffmpeg、python3(numpy scipy soundfile)
set -euo pipefail
cd "$(dirname "$0")"; mkdir -p out; PY=${PY:-python3}
[ -d node_modules ] || npm i
F=6570; C=1643; pids=()
for i in 0 1 2 3; do e=$(((i+1)*C)); [ $e -gt $F ] && e=$F; node render.js $((i*C)) $e 60 1 out/p$i.mp4 > out/p$i.log 2>&1 & pids+=($!); done
$PY audio/mix.py
for p in "${pids[@]}"; do wait $p; done
for i in 0 1 2 3; do echo "file 'p$i.mp4'"; done > out/list.txt
ffmpeg -v error -y -f concat -safe 0 -i out/list.txt -i out/mix.wav -c:v libx264 -preset medium -vf hqdn3d=2:1.5:4:3 -crf 25 -maxrate 6M -bufsize 12M -pix_fmt yuv420p -profile:v high -c:a aac -b:a 256k -af loudnorm=I=-14:TP=-1.2:LRA=14,aresample=48000,alimiter=limit=0.84:level=false -ar 48000 -movflags +faststart -shortest out/eclipse.mp4
ls -la out/eclipse.mp4
