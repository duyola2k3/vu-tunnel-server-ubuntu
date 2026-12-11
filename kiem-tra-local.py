#!/usr/bin/env python3
"""Kiem tra SOCKS5 local co nghe va tra loi khong, khong can Internet.
Gui greeting SOCKS5, doi reply 2 byte. Dung cho start.sh de biet gost/socks5.py
chet hay song, thay vi curl https (curl co the loi do mang chu khong phai do proxy).
Chay: python3 kiem-tra-local.py [host] [port] [user] [pass]
Exit 0 = SOCKS5 tra loi dung, 1 = khong noi duoc / tra loi sai.
"""
import socket
import sys

host = sys.argv[1] if len(sys.argv) > 1 else "127.0.0.1"
port = int(sys.argv[2]) if len(sys.argv) > 2 else 1080
user = sys.argv[3] if len(sys.argv) > 3 else None
password = sys.argv[4] if len(sys.argv) > 4 else None

try:
    s = socket.create_connection((host, port), timeout=5)
    # Greeting: VER=5, NMETHODS=1, METHOD=0x02 (user/pass) neu co user, khong thi 0x00
    if user:
        s.sendall(b"\x05\x01\x02")
    else:
        s.sendall(b"\x05\x01\x00")
    rep = s.recv(2)
    if len(rep) != 2 or rep[0] != 5:
        print(f"SOCKS5 tra loi sai: {rep!r}")
        sys.exit(1)
    if rep[1] == 0xFF:
        print("SOCKS5 tu choi phuong thuc xac thuc")
        sys.exit(1)
    if rep[1] == 0x02 and user is not None:
        # Sub-negotiation user/pass
        u = user.encode()
        p = (password or "").encode()
        s.sendall(b"\x01" + bytes([len(u)]) + u + bytes([len(p)]) + p)
        auth = s.recv(2)
        if len(auth) != 2 or auth[1] != 0:
            print(f"Xac thuc SOCKS5 that bai: {auth!r}")
            sys.exit(1)
    print("SOCKS5 local: OK")
    s.close()
    sys.exit(0)
except OSError as e:
    print(f"Khong noi duoc toi SOCKS5 {host}:{port}: {e}")
    sys.exit(1)
