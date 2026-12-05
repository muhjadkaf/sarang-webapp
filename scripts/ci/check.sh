#!/usr/bin/env bash
# Pemeriksaan minimal Sarang: node check, flutter analyze, compileall.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
WEBAPP="$ROOT/sarang-webapp"

echo "==> node --check worker.js"
( cd "$WEBAPP" && node --check worker.js )

echo "==> flutter analyze"
( cd "$WEBAPP" && flutter analyze )

echo "==> python compileall"
cd "$ROOT"
python -m compileall -q . -x '(^|/)(node_modules|build|\.git)(/|$)'
if [ -d addons ]; then python -m compileall -q addons; fi
if [ -d SARANG-SEMUT/addons ]; then python -m compileall -q SARANG-SEMUT/addons; fi

echo "OK"
