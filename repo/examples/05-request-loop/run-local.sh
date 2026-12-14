#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 老夫 <2379731846@qq.com>
# 05 · 本机跑一遍完整闭环：造临时库 → 起两个进程（ingest 写入、app 读取）→ 跑 loop.py → 收摊。
#
# 只连 127.0.0.1。用完即弃：库在 mktemp 目录里。
# 依赖：python3、ssh-keygen、curl。
set -eu

HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../.." && pwd)      # dc-repo 根：spec/ 与 evidence/ 在这一层
PORT=${PORT:-8011}
RPORT=${RPORT:-8012}
TMP=$(mktemp -d)

cleanup() {
  [ -n "${SRV:-}" ] && kill "$SRV" 2>/dev/null || true
  [ -n "${APP:-}" ] && kill "$APP" 2>/dev/null || true
  rm -rf "$TMP" 2>/dev/null || true
}
trap cleanup EXIT

echo "临时库：$TMP/ledger.db"
python3 "$ROOT/evidence/build_ledger.py" --db "$TMP/ledger.db" > "$TMP/build.log" 2>&1 || {
  echo "建库失败："; cat "$TMP/build.log"; exit 1; }

echo "起写入面 ingest（127.0.0.1:$PORT）"
LEDGER_DB="$TMP/ledger.db" PORT="$PORT" python3 "$ROOT/repo/deploy/app/ingest.py" \
  > "$TMP/ingest.log" 2>&1 &
SRV=$!

echo "起读面 app（127.0.0.1:$RPORT）"
LEDGER_DB="$TMP/ledger.db" VISITS_DB="$TMP/visits.db" PORT="$RPORT" \
  python3 "$ROOT/repo/deploy/app/app.py" > "$TMP/app.log" 2>&1 &
APP=$!

for _ in $(seq 1 60); do
  if curl -sf "http://127.0.0.1:$PORT/healthz" > /dev/null 2>&1 \
     && curl -sf "http://127.0.0.1:$RPORT/api/ledger/items?limit=1" > /dev/null 2>&1; then
    break
  fi
  sleep 0.25
done
if ! curl -sf "http://127.0.0.1:$PORT/healthz" > /dev/null 2>&1; then
  echo "写入面没起来，日志："; tail -20 "$TMP/ingest.log"; exit 1
fi
if ! curl -sf "http://127.0.0.1:$RPORT/api/ledger/items?limit=1" > /dev/null 2>&1; then
  echo "读面没起来，日志："; tail -20 "$TMP/app.log"; exit 1
fi

python3 "$HERE/loop.py" --base "http://127.0.0.1:$PORT" --read-base "http://127.0.0.1:$RPORT"
