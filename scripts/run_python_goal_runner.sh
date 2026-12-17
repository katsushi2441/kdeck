#!/usr/bin/env bash
set -euo pipefail

cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

load_env() {
  if [[ -f .env ]]; then
    set -a
    # shellcheck disable=SC1091
    source .env
    set +a
  fi
}

load_env
# 1回に投入するゴールは1つだけ（優先度の高い順の最初の1つ）なので、この間隔が1日に投入できる数の上限になる。
# 120秒だと1日約690回で、2026-12-16〜17 に間隔の短いゴール（kmind-x-reply-candidates 15分・kmail-sales-autoreply 10分）が
# 増えたら全回が埋まり、優先度45より後ろ（kurage-shorts-youtube-upload・heteml-session-clean など）が3日回らなかった。
# 30秒で1日約2,400回にした（2026-12-18）。
INTERVAL="${KDECK_PYTHON_GOAL_RUNNER_INTERVAL_SECONDS:-30}"
mkdir -p storage

while true; do
  {
    echo "===== $(date --iso-8601=seconds) kdeck python goal runner ====="
    # .env は毎回読み直す。
    # 外で1回だけ読むと、RQDB4AI のトークンを更新しても、このプロセスを再起動するまで
    # 古い値を子プロセスへ渡し続ける。2026-09-13 に実際に起きた:
    # トークンをローテーションして .env は直したのに、31時間前に起動したこのループが
    # 古いトークンを持ち続け、enqueue が2分おきに 403 Invalid bearer token で落ち、
    # kdeck のゴールが1件も投入されない状態になっていた（ログには出るがサービスは active のまま）。
    load_env
    python3 -m app.commander_tool growth-cycle
  } >> storage/python_goal_runner.log 2>&1 || true
  sleep "$INTERVAL"
done
