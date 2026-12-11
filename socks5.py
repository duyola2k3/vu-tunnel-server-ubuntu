#!/usr/bin/env python3
"""SOCKS5 server don gian, dung du phong khi khong tai duoc gost tren Termux.
Chi ho tro TCP CONNECT (khong UDP), co user/pass.
Chay: python3 socks5.py --host 127.0.0.1 --port 1080 --user vu --pass <mat-khau>
"""
import argparse
import socket
import struct
import threading

BUF = 65536


def recv_exact(conn, n):
    data = b""
    while len(data) < n:
        chunk = conn.recv(n - len(data))
        if not chunk:
            raise ConnectionError("client dong ket noi")
        data += chunk
    return data


def handle(client, user, password):
    remote = None
    try:
        # Greeting: VER, NMETHODS, METHODS
        ver, nmethods = struct.unpack("!BB", recv_exact(client, 2))
        methods = recv_exact(client, nmethods)
        if ver != 5:
            return
        # 0x00 = no auth, 0x02 = user/pass
        if user is not None and 0x02 in methods:
            client.sendall(b"\x05\x02")
            # Sub-negotiation: VER=1, ULEN, UNAME, PLEN, PASSWD
            recv_exact(client, 1)
            ulen = recv_exact(client, 1)[0]
            uname = recv_exact(client, ulen).decode("utf-8", "ignore")
            plen = recv_exact(client, 1)[0]
            passwd = recv_exact(client, plen).decode("utf-8", "ignore")
            if uname == user and passwd == password:
                client.sendall(b"\x01\x00")
            else:
                client.sendall(b"\x01\x01")
                return
        elif 0x00 in methods and user is None:
            client.sendall(b"\x05\x00")
        else:
            client.sendall(b"\x05\xff")
            return

        # Request: VER, CMD, RSV, ATYP, DST.ADDR, DST.PORT
        ver, cmd, _, atyp = struct.unpack("!BBBB", recv_exact(client, 4))
        if ver != 5 or cmd != 1:  # chi CONNECT
            client.sendall(b"\x05\x07\x00\x01\x00\x00\x00\x00\x00\x00")
            return
        if atyp == 1:  # IPv4
            host = socket.inet_ntoa(recv_exact(client, 4))
        elif atyp == 3:  # domain
            ln = recv_exact(client, 1)[0]
            host = recv_exact(client, ln).decode("utf-8", "ignore")
        elif atyp == 4:  # IPv6
            host = socket.inet_ntop(socket.AF_INET6, recv_exact(client, 16))
        else:
            return
        port = struct.unpack("!H", recv_exact(client, 2))[0]

        remote = socket.create_connection((host, port), timeout=15)
        # Reply: thanh cong, bind addr = dia chi local cua socket toi dich
        bind_ip, bind_port = remote.getsockname()[:2]
        try:
            bind = socket.inet_aton(bind_ip)
            client.sendall(b"\x05\x00\x00\x01" + bind + struct.pack("!H", bind_port))
        except OSError:
            client.sendall(b"\x05\x00\x00\x01\x00\x00\x00\x00\x00\x00")

        def pump(src, dst):
            try:
                while True:
                    data = src.recv(BUF)
                    if not data:
                        break
                    dst.sendall(data)
            except OSError:
                pass
            finally:
                try:
                    dst.shutdown(socket.SHUT_WR)
                except OSError:
                    pass

        t1 = threading.Thread(target=pump, args=(client, remote), daemon=True)
        t2 = threading.Thread(target=pump, args=(remote, client), daemon=True)
        t1.start()
        t2.start()
        t1.join()
        t2.join()
    except (OSError, ConnectionError, struct.error):
        pass
    finally:
        try:
            client.close()
        except OSError:
            pass
        if remote is not None:
            try:
                remote.close()
            except OSError:
                pass


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--host", default="127.0.0.1")
    p.add_argument("--port", type=int, default=1080)
    p.add_argument("--user", default=None)
    p.add_argument("--pass", dest="password", default=None)
    args = p.parse_args()

    srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind((args.host, args.port))
    srv.listen(64)
    print(f"SOCKS5 dang chay o {args.host}:{args.port} (auth={'co' if args.user else 'khong'})", flush=True)
    while True:
        client, _ = srv.accept()
        threading.Thread(target=handle, args=(client, args.user, args.password), daemon=True).start()


if __name__ == "__main__":
    main()
