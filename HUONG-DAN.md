# Vu Tunnel Server Ubuntu — v1.0

Tự tạo server tunnel riêng trên VPS Ubuntu thuê, không dùng Pinggy / ngrok nữa. Điện thoại (Termux) nối SSH ngược lên VPS, VPS mở cổng **11080** ra Internet. Ai nối tới `VPS:11080` sẽ ra IP 4G của điện thoại.

```
Người dùng -> VPS <IP-VPS>:11080
          -> SSH reverse tunnel -> điện thoại 127.0.0.1:1080 (socks5.py)
          -> ra Internet bằng 4G của điện thoại
```

Khác bản VM ở nhà (Vu Tunnel Riêng v1.0): VPS có IP public thật nên **không cần forward port trên modem, không cần so IP WAN**. Chỉ cần VPS mở firewall 22 + 11080-11089 — có 2 chỗ: `ufw` trên VPS (script tự mở) và firewall riêng trên trang quản lý của nhà cung cấp VPS (nếu có, phải mở tay).

Tối đa **10 điện thoại**, mỗi phone 1 cổng: phone 1 = 11080, phone 2 = 11081, …, phone 10 = 11089.

## Vì sao dùng SSH, không dùng frp / ngrok / gost?

Mấy binary Go (ngrok, gost, frp) là dạng ET_EXEC, Android chỉ chạy file PIE nên đều báo `has unexpected e_type: 2`, không bao giờ chạy được trên điện thoại. `ssh` / `autossh` có sẵn trong Termux, chạy được, và làm đúng việc của một tunnel.

## 0. Chuẩn bị

- 1 VPS Ubuntu **22.04 hoặc 24.04** (bất kỳ nhà cung cấp nào: Vyce, Vultr, DigitalOcean…), gói nhỏ nhất là đủ. Cần quyền root / sudo và biết IP public của VPS.
- 1 điện thoại Android, cài Termux bản F-Droid, có 4G.
- Đổi mật khẩu SOCKS5 trong `config.env` (chỉ chữ + số, không dùng `@@`, `:`, `/`).

## 1. Trên VPS Ubuntu

Copy thư mục `server/` lên VPS (hoặc giải nén cả gói lên VPS), rồi chạy:

```bash
bash server/setup-server.sh
```

Script làm: cài `openssh-server` + `ufw` + `fail2ban`, bật `GatewayPorts yes` + `AllowTcpForwarding yes` (không có dòng này thì tunnel chỉ nghe `localhost:11080` trên VPS, người khác không nối được), tạo user chuyên dụng `tunnel` (không shell, không mật khẩu, chỉ đăng nhập bằng SSH key), mở firewall `22` và `11080-11089`.

Cuối script nó in **IP public VPS** — ghi lại số này.

**Nếu VPS có firewall riêng trên trang quản lý** (Vyce / Vultr / DigitalOcean đều có): mở thêm `22` + `11080-11089` ở đó nữa. `ufw` trên VPS không mở được cái này, quên bước này là tunnel không nối được từ ngoài.

Kiểm tra lại bất cứ lúc nào:

```bash
bash server/kiem-tra-server.sh   # sshd, GatewayPorts, cổng đang nghe, IP public, phone đã đăng ký
bash server/xem-phone.sh         # xem nhanh phone nào đang nối, cổng nào đang mở
```

## 2. Trên điện thoại (Termux)

```bash
cd vu-tunnel-server-ubuntu
cp config.env.example config.env
nano config.env   # điền RELAY_HOST=<IP public VPS>, REMOTE_PORT=11080 (phone 1)
bash cai-dat.sh   # cài openssh + autossh, tạo SSH key, in public key ra
```

## 3. Đăng ký phone lên VPS (1 lần cho mỗi phone)

Trên VPS, chạy (phone 1 = số 1):

```bash
bash server/them-phone.sh phone01 1
```

Nó hỏi dán public key — dán đúng 1 dòng key mà `cai-dat.sh` vừa in ra trên điện thoại. Xong nó in địa chỉ proxy, vd `103.15.20.30:11080`.

Phone 2 thì `bash server/them-phone.sh phone02 2` (cổng 11081), nhớ sửa `REMOTE_PORT=11081` trong `config.env` của phone 2.

**Không dùng `ssh-copy-id`:** user `tunnel` không có mật khẩu, chỉ nhận key qua `them-phone.sh`.

## 4. Chạy và test

Trên điện thoại:

```bash
bash start.sh    # khởi động socks5.py + tunnel, in địa chỉ proxy
bash status.sh   # xem tunnel + SOCKS5 có chạy không
bash test.sh     # IP ra ngoài qua tunnel phải trùng IP 4G của điện thoại
bash stop.sh     # dừng tunnel + socks5.py
```

Địa chỉ proxy để điền vào VMOS / tool khác: `<IP-VPS>:11080`, user/pass SOCKS5 như trong `config.env`.

## Xử lý lỗi thường gặp

- `Tunnel CHET` + log báo `Permission denied` → chưa chạy `them-phone.sh`, hoặc dán sai key, hoặc sai `RELAY_USER` (phải là `tunnel`).
- `Tunnel CHET` + `Connection refused / timed out` → sai `RELAY_HOST`, VPS tắt, hoặc firewall riêng của nhà cung cấp VPS chưa mở 22 / 11080-11089.
- `ss -tlnp` trên VPS không thấy `:11080` → tunnel chưa nối, hoặc `GatewayPorts` chưa bật (chạy lại `setup-server.sh`).
- Nối được proxy nhưng IP ra ngoài không phải IP 4G → `socks5.py` trên điện thoại chưa chạy, hoặc điện thoại đang dùng WiFi chứ không phải 4G — tắt WiFi, chỉ bật 4G rồi `bash start.sh` lại.
- Đổi mật khẩu SOCKS5 xong mà VMOS vẫn báo lỗi → mật khẩu chỉ dùng chữ + số, đừng dùng `@@`.

## File trong gói

- `config.env.example` — cấu hình phone (copy thành `config.env`)
- `cai-dat.sh`, `start.sh`, `stop.sh`, `status.sh`, `test.sh` — chạy trên điện thoại (Termux)
- `socks5.py`, `kiem-tra-local.py` — SOCKS5 local (đã chạy được trên điện thoại, copy từ bản Pinggy v1.4)
- `server/setup-server.sh` — cài server tunnel trên VPS Ubuntu
- `server/them-phone.sh` — đăng ký 1 phone (cấp cổng + thêm SSH key)
- `server/kiem-tra-server.sh`, `server/xem-phone.sh` — kiểm tra VPS
