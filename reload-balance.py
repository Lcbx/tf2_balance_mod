"""Send Source RCON commands to the local TF2 server."""
import getpass
import os
import socket
import struct
import sys


def read_exact(sock, size):
    data = b""
    while len(data) < size:
        part = sock.recv(size - len(data))
        if not part:
            raise ConnectionError("Server closed the RCON connection")
        data += part
    return data


def receive(sock):
    size = struct.unpack("<i", read_exact(sock, 4))[0]
    if not 10 <= size <= 4 * 1024 * 1024:
        raise ValueError("Invalid RCON response length")
    packet = read_exact(sock, size)
    request_id, packet_type = struct.unpack("<ii", packet[:8])
    return request_id, packet_type, packet[8:-2].decode("utf-8", errors="replace")


def send(sock, request_id, packet_type, body):
    packet = struct.pack("<ii", request_id, packet_type) + body.encode("utf-8") + b"\0\0"
    sock.sendall(struct.pack("<i", len(packet)) + packet)


def main():
    password = getpass.getpass("Server RCON password: ")
    if not password:
        raise ValueError("RCON password cannot be empty")
    host = os.environ.get("TF2_RCON_HOST", "192.168.1.29")
    port = int(os.environ.get("TF2_RCON_PORT", "27015"))
    print(f"Connecting to RCON at {host}:{port}...")
    with socket.create_connection((host, port), timeout=10) as sock:
        send(sock, 1, 3, password)
        while True:
            request_id, packet_type, _ = receive(sock)
            if packet_type == 2:
                if request_id != 1:
                    raise ValueError("RCON authentication failed")
                break

        def command(text):
            send(sock, 2, 2, text)
            while True:
                request_id, _, body = receive(sock)
                if request_id == 2:
                    return body.strip()

        for name in sys.argv[1:]:
            result = command(f"sm plugins reload {name}.smx")
            if "is not loaded" in result:
                result = command(f"sm plugins load {name}.smx")
            print(result or f"No response for {name}.smx")
            if not any(text in result for text in ("successfully", "will be reloaded on the next frame")):
                raise RuntimeError(f"Could not reload {name}.smx; check the server console")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, RuntimeError) as error:
        sys.exit(f"Reload failed: {error}")
