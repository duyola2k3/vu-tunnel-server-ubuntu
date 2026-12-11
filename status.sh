#!/usr/bin/env bash
# Vu Tunnel Server Ubuntu - xem trang thai tren dien thoai
set -u
cd "$(dirname "$0")"
[ -f config.env ] && { set -a; . ./config.env; set +a; } || true
RELAY_HOST="${RELAY_HOST:-?}"
REMOTE_PORT="${REMOTE_PORT:-11080}"
SOCKS_PORT="${SOCKS_PORT:-1080}"
echo "== SOCKS5 local =="
if python3 kiem-tra-local.py 127.0.0.1 "$SOCKS_PORT" "${SOCKS_USER:-vu}" "${SOCKS_PASS:-}" >/dev/null 2>&1; then
  echo "socks5.py 127.0.0.1:$SOCKS_PORT: dang chay"
else
  echo "socks5.py 127.0.0.1:$SOCKS_PORT: KHONG chay"
fi
echo "== Tunnel SSH =="
if [ -f logs/tunnel.pid ] && kill -0 "$(cat logs/tunnel.pid)" 2>/dev/null; then
  echo "autossh: dang chay (pid $(cat logs/tunnel.pid))"
else
  echo "autossh: KHONG chay"
fi
ps aux 2>/dev/null | grep -E "autossh|socks5.py" | grep -v grep || ps -ef 2>/dev/null | grep -E "autossh|socks5.py" | grep -v grep || true
echo "== Dia chi proxy =="
echo "$RELAY_HOST:$REMOTE_PORT"
echo "== Log tunnel (5 dong cuoi) =="
tail -5 logs/tunnel.log 2>/dev/null || echo "(chua co log)"
