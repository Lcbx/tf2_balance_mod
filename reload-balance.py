"""Compile balance plugins and optionally reload them via Source RCON."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import getpass
import os
from pathlib import Path
import re
import shutil
import socket
import struct
import subprocess
import sys

ROOT = Path(__file__).resolve().parent
SOURCEMOD = ROOT / "tf2-server" / "tf" / "addons" / "sourcemod"
DEFAULT_HOST = "192.168.1.189"
DEFAULT_PORT = 27015
RELOAD_LOG = SOURCEMOD / "logs" / "reload-balance.log"


def port_number(value):
    try:
        port = int(value)
    except ValueError as error:
        raise argparse.ArgumentTypeError("port must be a number") from error
    if not 1 <= port <= 65535:
        raise argparse.ArgumentTypeError("port must be between 1 and 65535")
    return port


def parse_args():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("host", nargs="?", default=os.environ.get("TF2_RCON_HOST", DEFAULT_HOST),
                        help="server IP or hostname (default: TF2_RCON_HOST or %(default)s)")
    parser.add_argument("--port", type=port_number,
                        default=os.environ.get("TF2_RCON_PORT", str(DEFAULT_PORT)),
                        help="RCON port (default: TF2_RCON_PORT or %(default)s)")
    parser.add_argument("--build-only", action="store_true", help="compile without contacting the server")
    return parser.parse_args()


def compile_plugins():
    compiler = SOURCEMOD / "scripting" / "spcomp64.exe"
    if not compiler.is_file():
        raise FileNotFoundError("SourceMod compiler is missing; run bash setup-tf2.sh first.")
    sources = sorted((SOURCEMOD / "scripting" / "balance").glob("*.sp"))
    if not sources:
        raise FileNotFoundError("No balance plugins found in SourceMod scripting/balance.")
    for source in sources:
        if not re.fullmatch(r"[A-Za-z_][A-Za-z0-9_-]*", source.stem):
            raise ValueError(f"Unsupported plugin filename: {source.name}")
    plugins = SOURCEMOD / "plugins"
    plugins.mkdir(parents=True, exist_ok=True)
    gamedata = SOURCEMOD / "gamedata"
    gamedata.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(SOURCEMOD / "scripting" / "balance" / "balance-ammo.games.txt",
                    gamedata / "balance-ammo.txt")
    def compile_source(source):
        return subprocess.run(
            [str(compiler), str(source), "-i", str(SOURCEMOD / "scripting" / "include"),
             "-o", str(plugins / (source.stem + ".smx"))],
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        )

    workers = min(len(sources), os.cpu_count() or 1)
    print(f"Compiling {len(sources)} plugins with up to {workers} workers...", flush=True)
    failed = []
    with ThreadPoolExecutor(max_workers=workers) as executor:
        for source, result in zip(sources, executor.map(compile_source, sources)):
            print(f"Compiling {source.name}...", flush=True)
            print(result.stdout.decode(errors="replace"), end="", flush=True)
            if result.returncode:
                failed.append(source.name)
    if failed:
        raise RuntimeError(f"Compilation failed for: {', '.join(failed)}")
    return [source.stem for source in sources]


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


def reload_plugins(host, port, names):
    RELOAD_LOG.parent.mkdir(parents=True, exist_ok=True)
    RELOAD_LOG.write_text(f"Connecting to {host}:{port}\n", encoding="utf-8")

    def report(message):
        with RELOAD_LOG.open("a", encoding="utf-8") as log:
            log.write(message + "\n")
        print(message, flush=True)

    print(f"Reload progress log: {RELOAD_LOG}", flush=True)
    password = getpass.getpass("Server RCON password: ")
    if not password:
        raise ValueError("RCON password cannot be empty")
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

        for name in names:
            report(f"Reloading {name}.smx...")
            result = command(f"sm plugins reload {name}.smx")
            if "is not loaded" in result:
                report(f"Loading {name}.smx...")
                result = command(f"sm plugins load {name}.smx")
            report(result or f"No response for {name}.smx")
            if not any(text in result for text in ("successfully", "will be reloaded on the next frame")):
                raise RuntimeError(f"Could not reload {name}.smx; check the server console")


def main():
    args = parse_args()
    names = compile_plugins()
    if not args.build_only:
        reload_plugins(args.host, args.port, names)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, RuntimeError, subprocess.CalledProcessError) as error:
        sys.exit(f"Reload failed: {error}")
