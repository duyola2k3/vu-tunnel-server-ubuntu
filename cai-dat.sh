#!/usr/bin/env bash
# Vu Tunnel Server Ubuntu - cai dat TREN DIEN THOAI (Termux, ban F-Droid)
# Lam: cai openssh + autossh, tao SSH key (neu chua co), in public key de chep len VM.
# Khong tai binary Go (ngrok/gost/frp) - cai nao cung loi ET_EXEC tren Android.
set -u
cd "$(dirname "$0")"
[ -f config.env ] || { echo "Thieu config.env - chay: cp config.env.example config.env roi dien RELAY_USER + mat khau."; exit 1; }
echo "== Cai openssh + autossh =="
pkg install -y openssh autossh 2>&1 | tail -3
command -v ssh >/dev/null 2>&1 || { echo "ssh chua cai duoc"; exit 1; }
command -v autossh >/dev/null 2>&1 || { echo "autossh chua cai duoc"; exit 1; }
echo "ssh + autossh: OK"
echo ""
echo "== SSH key =="
mkdir -p ~/.ssh && chmod 700 ~/.ssh
if [ ! -f ~/.ssh/id_ed25519 ]; then
  ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519
else
  echo "Da co key ~/.ssh/id_ed25519 - dung lai key nay"
fi
echo ""
echo "== Chep public key nay len VPS (1 lan duy nhat cho moi phone) =="
echo "--- BAT DAU KEY ---"
cat ~/.ssh/id_ed25519.pub
echo "--- HET KEY ---"
echo ""
echo "Tren VPS, chay (phone 1 = so 1, phone 2 = so 2, ...):"
echo "  bash server/them-phone.sh phone01 1"
echo "roi dan key o tren vao khi no hoi."
echo ""
echo "KHONG dung ssh-copy-id: user tunnel tren VPS khong co mat khau, chi nhan key qua them-phone.sh."
echo ""
echo "Xong roi chay: bash start.sh"
