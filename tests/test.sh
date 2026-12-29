#!/usr/bin/env bash
set -euo pipefail
bash ./tests/assets.sh
engine=${GODOT:-godot}
logs=$(mktemp -d)
pids=()
cleanup() {
  for pid in "${pids[@]}"; do kill "$pid" 2>/dev/null || true; done
  rm -rf "$logs"
}
trap cleanup EXIT
export XDG_DATA_HOME="$logs/data"
export PBT_CHECK_VIDEO=1
"$engine" --headless --path . --script res://tests/check.gd > "$logs/check" 2>&1 || { cat "$logs/check"; exit 1; }
grep -q 'CHECKS 0' "$logs/check" || { cat "$logs/check"; exit 1; }
"$engine" --headless --path . --quit-after 620 -- --server > "$logs/server" 2>&1 &
pids+=("$!")
for i in {1..80}; do
  if grep -q 'SERVER READY' "$logs/server"; then break; fi
  sleep .1
done
grep -q 'SERVER READY' "$logs/server" || { cat "$logs/server"; exit 1; }
for i in 1 2; do
  "$engine" --headless --path . --quit-after "$((285+i*35))" -- --join > "$logs/client$i" 2>&1 &
  pids+=("$!")
done
for i in 1 2; do wait "${pids[i]}"; done
cat "$logs/check" "$logs/server" "$logs"/client*
if grep -E 'ERROR|FALLO' "$logs/check" "$logs/server" "$logs"/client*; then exit 1; fi
grep -q 'ROUND 1' "$logs/server"
for i in 1 2; do grep -q 'LIVE' "$logs/client$i"; done
echo 'OK: simulación, servidor y dos clientes'
