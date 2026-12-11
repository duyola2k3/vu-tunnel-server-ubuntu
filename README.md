# Vu Tunnel Server Ubuntu v1.0

Tự tạo server tunnel riêng trên VPS Ubuntu thuê, không dùng Pinggy / ngrok nữa.

Điện thoại (Termux) chạy `socks5.py` + `autossh -R 0.0.0.0:11080:localhost:1080` lên VPS, ai nối tới `VPS:11080` sẽ ra IP 4G của điện thoại. Tối đa 10 phone, phone 1 = 11080, phone 2 = 11081, tới 11089.

Dùng SSH vì `ssh`/`autossh` có sẵn trong Termux — binary Go (ngrok/gost/frp) lỗi `ET_EXEC` nên không chạy được trên Android.

## Cài đặt

Xem đầy đủ trong `HUONG-DAN.md`.

1. Trên VPS Ubuntu 22.04/24.04: `bash server/setup-server.sh`
2. Trên điện thoại: điền `RELAY_HOST=<IP VPS>` vào `config.env`, `bash cai-dat.sh` lấy SSH key
3. Trên VPS: `bash server/them-phone.sh phone01 1`, dán key vào khi nó hỏi, rồi trên điện thoại `bash start.sh && bash test.sh`
