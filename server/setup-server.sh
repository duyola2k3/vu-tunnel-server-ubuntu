#!/usr/bin/env bash
# Vu Tunnel Server Ubuntu - setup TREN VPS Ubuntu thue (22.04 / 24.04)
# Chay TREN VPS, khong chay tren dien thoai.
# Lam: cai openssh-server + ufw + fail2ban, bat GatewayPorts (de tunnel
# nghe 0.0.0.0:11080-11089, khong chi localhost), tao user chuyen dung
# `tunnel` (khong shell, khong mat khau, chi dang nhap bang SSH key),
# mo firewall 22 + 11080-11089.
# VPS co IP public that nen KHONG can forward port tren modem nhu ban VM o nha.
set -u
if [ "$(id -u)" -ne 0 ]; then
  echo "Chay bang root, hoac: sudo bash server/setup-server.sh"
  exit 1
fi
echo "== 1. Cai openssh-server + ufw + fail2ban =="
apt update && apt install -y openssh-server ufw curl fail2ban || { echo "apt loi - kiem tra mang tren VPS"; exit 1; }

echo "== 2. Cau hinh sshd (backup cu) =="
cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak.tunnel-$(date +%Y%m%d-%H%M%S) 2>/dev/null || true
set_sshd() { # $1=key $2=value
  if grep -qE "^#?${1}[[:space:]]" /etc/ssh/sshd_config; then
    sed -i -E "s|^#?${1}[[:space:]].*|${1} ${2}|" /etc/ssh/sshd_config
  else
    echo "${1} ${2}" >> /etc/ssh/sshd_config
  fi
}
set_sshd Port 22
set_sshd GatewayPorts yes
set_sshd AllowTcpForwarding yes
set_sshd ClientAliveInterval 30
set_sshd ClientAliveCountMax 3
echo "--- sshd_config (cac dong lien quan) ---"
grep -E "^(Port|GatewayPorts|AllowTcpForwarding|ClientAlive)" /etc/ssh/sshd_config || true

echo "== 3. Tao user tunnel (chi SSH key, khong shell, khong mat khau) =="
if id tunnel >/dev/null 2>&1; then
  echo "User tunnel da co - giu nguyen, chi cap nhat shell + khoa mat khau"
else
  useradd -m -s /usr/sbin/nologin tunnel
fi
usermod -s /usr/sbin/nologin tunnel
passwd -l tunnel 2>/dev/null || true
mkdir -p /home/tunnel/.ssh
touch /home/tunnel/.ssh/authorized_keys /home/tunnel/phones.txt
chmod 700 /home/tunnel/.ssh
chmod 600 /home/tunnel/.ssh/authorized_keys
chmod 644 /home/tunnel/phones.txt
chown -R tunnel:tunnel /home/tunnel/.ssh /home/tunnel/phones.txt

echo "== 4. Khoi dong lai ssh + fail2ban =="
systemctl enable --now ssh
systemctl restart ssh
systemctl is-active ssh
systemctl enable --now fail2ban 2>/dev/null || echo "fail2ban khong bat duoc - bo qua, khong anh huong tunnel"

echo "== 5. Mo firewall ufw: 22 + 11080-11089 =="
ufw allow 22/tcp
ufw allow 11080:11089/tcp
ufw --force enable
ufw status | grep -E "22|11080" || true

echo "== 6. Kiem tra =="
PUB="$(curl -4 -s --max-time 10 api.ipify.org || echo '?')"
echo "IP public VPS: $PUB"
echo "IP LAN VPS   : $(hostname -I 2>/dev/null | awk '{print $1}')"
ss -tlnp 2>/dev/null | grep -E ":22\b" || echo "CHUA thay sshd nghe :22 - kiem tra lai systemctl status ssh"
echo ""
echo "XONG. Tiep theo:"
echo "  1. Tren dien thoai: bash cai-dat.sh (lay SSH key), roi tren VPS chay:"
echo "       bash server/them-phone.sh phone01 1"
echo "     roi dan public key vao khi no hoi (phone 1 = cong 11080, phone 2 = 11081, ...)."
echo "  2. Tren dien thoai, dien config.env: RELAY_HOST=$PUB  RELAY_USER=tunnel  REMOTE_PORT=11080"
echo "     roi: bash start.sh && bash test.sh"
echo "  3. Neu VPS co firewall rieng tren trang quan ly (vd Vyce / Vultr / DigitalOcean),"
echo "     mo them 22 + 11080-11089 o do nua - ufw tren VPS khong mo duoc cai do."
echo "Dia chi proxy khi xong: $PUB:11080 (user/pass SOCKS5 trong config.env tren dien thoai)"
