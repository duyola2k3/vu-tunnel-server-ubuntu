#!/usr/bin/env bash
# Vu Tunnel Server Ubuntu - chay TREN DIEN THOAI (Termux)
# Luong: socks5.py o 127.0.0.1:1080 -> SSH reverse tunnel -> VPS 0.0.0.0:11080
# Ai noi toi VPS:11080 se ra IP 4G cua dien thoai.
# Khong dung ngrok/gost/frp (binary Go loi ET_EXEC tren Android).
set -u
cd "$(dirname "$0")"
[ -f config.env ] || { echo "Thieu config.env - chay: cp config.env.example config.env roi dien RELAY_USER + mat khau."; exit 1; }
set -a; . ./config.env; set +a
: "${RELAY_HOST:?Chua dien RELAY_HOST trong config.env}"
: "${RELAY_USER:?Chua dien RELAY_USER trong config.env}"
: "${SOCKS_USER:?Chua dien SOCKS_USER trong config.env}"
: "${SOCKS_PASS:?Chua dien SOCKS_PASS trong config.env}"
RELAY_SSH_PORT="${RELAY_SSH_PORT:-22}"
SOCKS_PORT="${SOCKS_PORT:-1080}"
REMOTE_PORT="${REMOTE_PORT:-11080}"
mkdir -p logs
command -v termux-wake-lock >/dev/null 2>&1 && termux-wake-lock || true
bash stop.sh >/dev/null 2>&1 || true
sleep 1

echo "== SOCKS5 local 127.0.0.1:$SOCKS_PORT =="
if ! python3 kiem-tra-local.py 127.0.0.1 "$SOCKS_PORT" "$SOCKS_USER" "$SOCKS_PASS" >/dev/null 2>&1; then
  echo "Chua co SOCKS5 local - khoi dong socks5.py..."
  nohup python3 socks5.py --host 127.0.0.1 --port "$SOCKS_PORT" --user "$SOCKS_USER" --pass "$SOCKS_PASS" >logs/socks5.log 2>&1 &
  echo $! > logs/socks5.pid
  sleep 2
  if python3 kiem-tra-local.py 127.0.0.1 "$SOCKS_PORT" "$SOCKS_USER" "$SOCKS_PASS"; then
    echo "socks5.py: dang chay, SOCKS5 local OK"
  else
    echo "CANH BAO: socks5.py khong tra loi - xem logs/socks5.log"
    tail -5 logs/socks5.log 2>/dev/null
  fi
else
  echo "SOCKS5 local: OK (da chay san)"
fi

echo "== SSH reverse tunnel -> $RELAY_USER@$RELAY_HOST:$RELAY_SSH_PORT (mo $REMOTE_PORT tren VPS) =="
# -R 0.0.0.0:REMOTE:localhost:LOCAL : can GatewayPorts yes tren VPS moi nghe duoc 0.0.0.0
# ExitOnForwardFailure: forward hong thi autossh thoat + tu noi lai, khong chay am tham.
nohup autossh -M 0 -N -o ServerAliveInterval=30 -o ServerAliveCountMax=3 \
  -o ExitOnForwardFailure=yes -o StrictHostKeyChecking=accept-new \
  -R "0.0.0.0:${REMOTE_PORT}:localhost:${SOCKS_PORT}" \
  -p "$RELAY_SSH_PORT" "$RELAY_USER@$RELAY_HOST" >logs/tunnel.log 2>&1 &
echo $! > logs/tunnel.pid
sleep 4
if kill -0 "$(cat logs/tunnel.pid)" 2>/dev/null; then
  echo "Tunnel: dang chay (pid $(cat logs/tunnel.pid))"
else
  echo "Tunnel CHET - xem logs/tunnel.log:"
  tail -10 logs/tunnel.log 2>/dev/null
  echo "Thuong la: sai RELAY_USER / chua chay them-phone.sh tren VPS / sai RELAY_HOST / firewall VPS chua mo cong."
  exit 1
fi
echo ""
echo "Dia chi proxy de dung (ai cung noi duoc, khong can cung LAN):"
echo "  $RELAY_HOST:$REMOTE_PORT"
echo "User/pass SOCKS5: $SOCKS_USER / (mat khau trong config.env)"
echo "Test nhanh: bash test.sh"
