#!/usr/bin/env bash
# Vu Tunnel Server Ubuntu - xem nhanh phone nao dang noi tunnel, cong nao dang mo
# Chay TREN VPS.
set -u
echo "== Phone da dang ky (ten - cong - ngay them) =="
cat /home/tunnel/phones.txt 2>/dev/null || echo "(chua co phone nao)"
echo ""
echo "== Cong tunnel dang mo tren VPS (11080-11089) =="
ss -tlnp 2>/dev/null | grep -E ":1108[0-9]\b" || sudo ss -tlnp 2>/dev/null | grep -E ":1108[0-9]\b" || echo "(khong co tunnel nao dang mo - phone chua start.sh hoac tunnel chet)"
echo ""
echo "== IP public VPS =="
curl -4 -s --max-time 10 api.ipify.org || echo '?'; echo ""
