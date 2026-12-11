#!/usr/bin/env bash
# Vu Tunnel Server Ubuntu - them 1 dien thoai vao VPS
# Chay TREN VPS (root hoac sudo), sau khi chay setup-server.sh.
# Cach dung:
#   bash server/them-phone.sh phone01 1
#   bash server/them-phone.sh phone02 2  < file-key.pub
#   cat ~/id_ed25519.pub | bash server/them-phone.sh phone01 1
# So thu tu 1-10 -> cong 11080-11089 (1=11080, 2=11081, ...).
# Script hoi dan public key cua dien thoai (1 dong bat dau ssh-ed25519 / ssh-rsa),
# ghi vao /home/tunnel/.ssh/authorized_keys + ghi so do vao /home/tunnel/phones.txt.
set -u
NAME="${1:-}"
NUM="${2:-}"
[ -n "$NAME" ] || { echo "Dung: bash server/them-phone.sh <ten-phone> <so 1-10> [file-key.pub]"; echo "Vd: bash server/them-phone.sh phone01 1"; exit 1; }
[ -n "$NUM" ] || { echo "Thieu so thu tu (1-10). Vd: bash server/them-phone.sh phone01 1"; exit 1; }
case "$NUM" in
  ''|*[!0-9]*) echo "So thu tu phai la so 1-10, ban nhap: $NUM"; exit 1;;
esac
if [ "$NUM" -lt 1 ] || [ "$NUM" -gt 10 ]; then echo "So thu tu chi 1-10."; exit 1; fi
PORT=$((11079 + NUM))
AUTH=/home/tunnel/.ssh/authorized_keys
LIST=/home/tunnel/phones.txt
id tunnel >/dev/null 2>&1 || { echo "Chua co user tunnel - chay setup-server.sh truoc."; exit 1; }
if grep -q "^${NAME} " "$LIST" 2>/dev/null; then
  echo "Ten $NAME da co trong phones.txt:"
  grep "^${NAME} " "$LIST"
  echo "Muon doi key thi xoa dong do trong $LIST va dong key cu trong $AUTH roi chay lai."
  exit 1
fi
if grep -q " ${PORT}$" "$LIST" 2>/dev/null; then
  echo "Cong $PORT da co phone khac dung:"
  grep " ${PORT}$" "$LIST"
  exit 1
fi
# Lay key: uu tien file truyen vao $3, sau do stdin neu co du lieu, cuoi cung hoi nhap tay.
KEY=""
if [ -n "${3:-}" ] && [ -f "$3" ]; then
  KEY="$(head -n 1 "$3")"
elif [ ! -t 0 ]; then
  KEY="$(head -n 1)"
fi
if [ -z "$KEY" ]; then
  echo ""
  echo "Dan public key cua dien thoai vao (1 dong, bat dau ssh-ed25519 hoac ssh-rsa),"
  echo "lay bang: tren dien thoai chay bash cai-dat.sh roi copy dong key no in ra."
  echo -n "Key: "
  read -r KEY
fi
case "$KEY" in
  ssh-ed25519\ *|ssh-rsa\ *|ecdsa-sha2-nistp256\ *) ;;
  *) echo "Key khong dung dinh dang - phai bat dau ssh-ed25519 / ssh-rsa. Ban dan: ${KEY:0:40}"; exit 1;;
esac
# Han che key nay: khong shell, khong chuyen tiep dai ly/X11, chi de mo tunnel.
# (permitopen chi gioi han forward noi bo; reverse tunnel -R van can GatewayPorts yes o sshd.)
printf '%s %s\n' "no-pty,no-agent-forwarding,no-X11-forwarding" "$KEY" >> "$AUTH"
printf '%s %s %s\n' "$NAME" "$PORT" "$(date +%Y-%m-%d)" >> "$LIST"
chmod 600 "$AUTH"
chown tunnel:tunnel "$AUTH" "$LIST"
PUB="$(curl -4 -s --max-time 10 api.ipify.org || echo '<IP-VPS>')"
echo ""
echo "XONG: $NAME -> cong $PORT"
echo "Dia chi proxy: $PUB:$PORT"
echo "Tren dien thoai, dien config.env: RELAY_HOST=$PUB  RELAY_USER=tunnel  REMOTE_PORT=$PORT"
echo "roi: bash start.sh && bash test.sh"
echo "Xem tat ca phone: bash server/xem-phone.sh"
