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
import tempfile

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
    gamedata = SOURCEMOD / "gamedata"
    with tempfile.TemporaryDirectory(prefix="balance-build-", dir=SOURCEMOD) as directory:
        stage = Path(directory)

        def compile_source(source):
            return subprocess.run(
                [str(compiler), str(source), "-i", str(SOURCEMOD / "scripting" / "include"),
                 "-o", str(stage / (source.stem + ".smx"))],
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

        staged_gamedata = stage / "balance-ammo.txt"
        shutil.copyfile(SOURCEMOD / "scripting" / "balance" / "balance-ammo.games.txt", staged_gamedata)
        plugins.mkdir(parents=True, exist_ok=True)
        gamedata.mkdir(parents=True, exist_ok=True)
        files = [(stage / (source.stem + ".smx"), plugins / (source.stem + ".smx"))
                 for source in sources]
        files.append((staged_gamedata, gamedata / "balance-ammo.txt"))
        install_files(files, stage)
    return [source.stem for source in sources]


def install_files(files, stage):
    """Install a successful build, restoring previous files if installation fails."""
    backups = stage / "backups"
    backups.mkdir()
    installed = []
    try:
        for index, (source, destination) in enumerate(files):
            backup = backups / str(index) if destination.exists() else None
            if backup is not None:
                shutil.copy2(destination, backup)
            os.replace(source, destination)
            installed.append((destination, backup))
    except OSError as error:
        failures = []
        for destination, backup in reversed(installed):
            try:
                if backup is None:
                    destination.unlink()
                else:
                    os.replace(backup, destination)
            except OSError as restore_error:
                failures.append(f"{destination}: {restore_error}")
        if failures:
            raise RuntimeError(f"Installation failed: {error}; rollback failed: {'; '.join(failures)}") from error
        raise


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


class RconCommands:
    def __init__(self, sock):
        self.sock = sock
        self.next_id = 2

    def command(self, text):
        request_id = self.next_id
        marker_id = request_id + 1
        self.next_id += 2
        send(self.sock, request_id, 2, text)
        # Source RCON responds to this empty packet after all command output.
        send(self.sock, marker_id, 0, "")
        parts = []
        while True:
            response_id, packet_type, body = receive(self.sock)
            if response_id == marker_id:
                if packet_type != 0:
                    raise ValueError(f"Unexpected RCON marker type {packet_type}")
                # SRCDS first flushes an empty packet, then sends the marker.
                if body:
                    break
                continue
            if response_id != request_id or packet_type != 0:
                raise ValueError(f"Unexpected RCON response (id {response_id}, type {packet_type})")
            parts.append(body)
        return "".join(parts).strip()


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

        command = RconCommands(sock).command

        for name in names:
            report(f"Reloading {name}.smx...")
            result = command(f"sm plugins reload {name}.smx")
            if "is not loaded" in result:
                report(f"Loading {name}.smx...")
                result = command(f"sm plugins load {name}.smx")
            report(result or f"No response for {name}.smx")
            if "will be reloaded on the next frame" in result:
                raise RuntimeError(f"Reload of {name}.smx was deferred; check its status on the server")
            if "failed" in result.lower() or "error" in result.lower() or "successfully" not in result:
                raise RuntimeError(f"Could not reload {name}.smx; check the server console")
            status = command(f"sm plugins info {name}.smx")
            if not re.search(r"(?im)^\s*Status:\s*running\s*$", status):
                report(status or f"No status response for {name}.smx")
                raise RuntimeError(f"{name}.smx is not confirmed running; check the server console")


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
