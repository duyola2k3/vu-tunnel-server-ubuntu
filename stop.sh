#!/usr/bin/env bash
# Vu Tunnel Server Ubuntu - dung tunnel + SOCKS5 local tren dien thoai
set -u
cd "$(dirname "$0")"
for f in logs/tunnel.pid logs/socks5.pid; do
  if [ -f "$f" ]; then
    pid="$(cat "$f" 2>/dev/null || true)"
    [ -n "${pid:-}" ] && kill "$pid" 2>/dev/null || true
    rm -f "$f"
  fi
done
pkill -f "autossh" 2>/dev/null || true
pkill -f "socks5.py" 2>/dev/null || true
sleep 1
echo "Da dung tunnel + socks5.py"
