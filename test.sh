#!/usr/bin/env bash
# Vu Tunnel Server Ubuntu - test proxy qua VPS, xem IP ra ngoai co phai IP 4G cua dien thoai khong
# Test qua RELAY_HOST (VPS). So voi IP that cua dien thoai (khong proxy).
set -u
cd "$(dirname "$0")"
[ -f config.env ] || { echo "Thieu config.env"; exit 1; }
set -a; . ./config.env; set +a
: "${RELAY_HOST:?Chua dien RELAY_HOST}"
: "${SOCKS_USER:?Chua dien SOCKS_USER}"
: "${SOCKS_PASS:?Chua dien SOCKS_PASS}"
REMOTE_PORT="${REMOTE_PORT:-11080}"
echo "IP that cua dien thoai (khong proxy): $(curl -s --max-time 10 api.ipify.org || echo '?')"
echo ""
echo "Test qua relay $RELAY_HOST:$REMOTE_PORT ..."
OUT="$(curl -s --max-time 15 --socks5-hostname "${SOCKS_USER}:${SOCKS_PASS}@${RELAY_HOST}:${REMOTE_PORT}" api.ipify.org || echo '')"
if [ -n "$OUT" ]; then
  echo "IP ra ngoai qua tunnel: $OUT"
  echo "Neu $OUT trung IP that o tren -> tunnel DUNG, proxy ra IP 4G dien thoai."
else
  echo "KHONG noi duoc qua $RELAY_HOST:$REMOTE_PORT"
  echo "Kiem tra: bash status.sh ; tren VPS: bash server/kiem-tra-server.sh"
fi
