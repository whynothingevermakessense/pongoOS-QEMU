#!/usr/bin/env python3
# Upload a file to pongoOS over the QEMU upload UART (no USB needed).
#
# QEMU setup (serial0 = console, serial1 = upload):
#   -chardev socket,id=upload,path=/tmp/pongo-upload.sock,server=on,wait=off \
#   -serial stdio -serial chardev:upload
#
# Then run `upload` at the pongoOS prompt and, on the host:
#   scripts/upload_qemu.py <file> [command] [socket]
# The command (default "modload") is queued to run after the file lands.
import socket
import struct
import sys

MAGIC = 0x504F4E47  # "PONG"


def main():
    if len(sys.argv) < 2:
        sys.exit(f"usage: {sys.argv[0]} <file> [command] [socket]")
    path = sys.argv[1]
    command = sys.argv[2] if len(sys.argv) > 2 else "modload"
    sock_path = sys.argv[3] if len(sys.argv) > 3 else "/tmp/pongo-upload.sock"

    data = open(path, "rb").read()
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(30)
    s.connect(sock_path)
    s.sendall(struct.pack(">II", MAGIC, len(data)) + data + (command + "\n").encode())
    ack = s.recv(1)
    s.close()
    if ack != b"K":
        sys.exit("upload failed: no ack from pongoOS")
    print(f"uploaded {len(data)} bytes; queued {command!r}")


if __name__ == "__main__":
    main()
