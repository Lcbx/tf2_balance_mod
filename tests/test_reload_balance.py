import importlib.util
import io
import json
import os
import subprocess
import sys
import threading
from contextlib import redirect_stdout
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch


SPEC = importlib.util.spec_from_file_location("reload_balance", Path(__file__).resolve().parents[1] / "reload-balance.py")
reload_balance = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(reload_balance)


class Socket:
    def __init__(self):
        self.sent = []

    def sendall(self, packet):
        self.sent.append(packet)

    def __enter__(self):
        return self

    def __exit__(self, *args):
        pass


class ReloadTests(unittest.TestCase):
    def test_incremental_build_checks_sources_includes_and_compiler(self):
        with tempfile.TemporaryDirectory() as directory:
            sm = Path(directory)
            scripting = sm / "scripting"
            balance = scripting / "balance"
            includes = scripting / "include"
            plugins = sm / "plugins"
            balance.mkdir(parents=True)
            includes.mkdir()
            plugins.mkdir()
            compiler = scripting / "spcomp64.exe"
            shared = includes / "shared.inc"
            local = balance / "shared.spinc"
            sources = [balance / "first.sp", balance / "second.sp"]
            outputs = [plugins / "first.smx", plugins / "second.smx"]
            for path in [compiler, shared, local, *sources, *outputs]:
                path.touch()
                os.utime(path, (1_000_000_000, 1_000_000_000))
            for output in outputs:
                os.utime(output, (1_100_000_000, 1_100_000_000))
            (balance / "balance-ammo.games.txt").write_text("gamedata")
            (sm / "gamedata").mkdir()
            (sm / "gamedata" / "balance-ammo.txt").write_text("gamedata")
            state = {"includes": ["scripting/balance/shared.spinc", "scripting/include/shared.inc"],
                     "plugins": {"first": 1, "second": 1}, "servers": {}}
            (sm / ".balance-build-state.json").write_text(json.dumps(state))
            compiled = []

            def compile_fake(args, **kwargs):
                compiled.append(Path(args[1]).name)
                Path(args[args.index("-o") + 1]).write_text("compiled")
                return type("Result", (), {"returncode": 0, "stdout": b""})()

            with patch.object(reload_balance, "SOURCEMOD", sm), patch.object(reload_balance.subprocess, "run", side_effect=compile_fake), redirect_stdout(io.StringIO()):
                self.assertEqual(reload_balance.compile_plugins()["plugins"], {"first": 1, "second": 1})
                self.assertEqual(compiled, [])
                os.utime(sources[0], (1_200_000_000, 1_200_000_000))
                self.assertEqual(reload_balance.compile_plugins()["plugins"], {"first": 2, "second": 1})
                self.assertEqual(compiled, ["first.sp"])
                compiled.clear()
                outputs[1].unlink()
                self.assertEqual(reload_balance.compile_plugins()["plugins"], {"first": 2, "second": 2})
                self.assertEqual(compiled, ["second.sp"])
                for dependency in [shared, local, compiler]:
                    compiled.clear()
                    newest = max(output.stat().st_mtime_ns for output in outputs)
                    os.utime(dependency, ns=(newest + 1_000_000_000, newest + 1_000_000_000))
                    reload_balance.compile_plugins()
                    self.assertCountEqual(compiled, ["first.sp", "second.sp"])
                    os.utime(dependency, (1_000_000_000, 1_000_000_000))
                compiled.clear()
                (balance / "balance-ammo.games.txt").write_text("changed gamedata")
                before = reload_balance.load_state()["plugins"]
                after = reload_balance.compile_plugins()["plugins"]
                self.assertEqual(after, {name: revision + 1 for name, revision in before.items()})
                self.assertEqual(compiled, [])
                local.unlink()
                previous_state = reload_balance.load_state()
                with patch.object(reload_balance.subprocess, "run", return_value=type("Result", (), {"returncode": 1, "stdout": b"missing include"})()):
                    with self.assertRaisesRegex(RuntimeError, "Compilation failed"):
                        reload_balance.compile_plugins()
                self.assertEqual(reload_balance.load_state(), previous_state)
                reload_balance.compile_plugins()
                self.assertCountEqual(compiled, ["first.sp", "second.sp"])

    def test_reload_state_survives_failure_and_is_per_server(self):
        with tempfile.TemporaryDirectory() as directory:
            sm = Path(directory)
            state = {"includes": [], "plugins": {"first": 1}, "servers": {}}
            args = type("Args", (), {"build_only": False, "host": "localhost", "port": 27015})()
            with patch.object(reload_balance, "SOURCEMOD", sm), \
                 patch.object(reload_balance, "parse_args", return_value=args), \
                 patch.object(reload_balance, "compile_plugins", return_value=state), \
                 patch.object(reload_balance, "reload_plugins", side_effect=RuntimeError("failure")):
                with self.assertRaises(RuntimeError):
                    reload_balance.main()
                self.assertEqual(state["servers"], {})
            with patch.object(reload_balance, "SOURCEMOD", sm), \
                 patch.object(reload_balance, "parse_args", return_value=args), \
                 patch.object(reload_balance, "compile_plugins", return_value=state), \
                 patch.object(reload_balance, "reload_plugins") as reload_call:
                reload_balance.main()
                reload_call.assert_called_once_with("localhost", 27015, ["first"])
                reload_balance.main()
                self.assertEqual(reload_call.call_count, 1)
                args.port = 27016
                reload_balance.main()
                reload_call.assert_called_with("localhost", 27016, ["first"])
                self.assertEqual(len(reload_balance.load_state()["servers"]), 2)
                state["plugins"]["first"] = 2
                args.port = 27015
                reload_balance.main()
                args.port = 27016
                reload_balance.main()
                self.assertEqual(reload_call.call_count, 4)

    def test_build_lock_serializes_processes(self):
        script = """
import importlib.util, pathlib, sys
spec = importlib.util.spec_from_file_location('reload_balance', sys.argv[1])
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
module.SOURCEMOD = pathlib.Path(sys.argv[2])
with module.build_lock():
    print('locked', flush=True)
    sys.stdin.readline()
"""
        with tempfile.TemporaryDirectory() as directory:
            command = [sys.executable, "-c", script, str(Path(SPEC.origin)), directory]
            first = subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
            second = None
            try:
                self.assertEqual(first.stdout.readline().strip(), "locked")
                second = subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
                acquired = threading.Event()
                reader = threading.Thread(target=lambda: (second.stdout.readline(), acquired.set()), daemon=True)
                reader.start()
                self.assertFalse(acquired.wait(0.5))
                first.stdin.write("release\n")
                first.stdin.flush()
                self.assertTrue(acquired.wait(5))
                second.stdin.write("release\n")
                second.stdin.flush()
                self.assertEqual(first.wait(timeout=5), 0)
                self.assertEqual(second.wait(timeout=5), 0)
            finally:
                for process in (first, second):
                    if process is not None:
                        if process.poll() is None:
                            process.kill()
                            process.wait()
                        process.stdin.close()
                        process.stdout.close()

    def test_no_changes_skips_rcon(self):
        args = type("Args", (), {"build_only": False, "host": "localhost", "port": 27015})()
        state = {"includes": [], "plugins": {"first": 1},
                 "servers": {json.dumps(["localhost", 27015]): {"first": 1}}}
        with tempfile.TemporaryDirectory() as directory, \
             patch.object(reload_balance, "SOURCEMOD", Path(directory)), \
             patch.object(reload_balance, "parse_args", return_value=args), \
             patch.object(reload_balance, "compile_plugins", return_value=state), \
             patch.object(reload_balance, "reload_plugins") as reload_call, redirect_stdout(io.StringIO()):
            reload_balance.main()
            reload_call.assert_not_called()

    def test_multipart_responses_are_separated_and_marker_drained(self):
        sock = Socket()
        replies = iter([(2, 0, "first "), (2, 0, "reply"), (3, 0, ""),
                        (3, 0, "\0\1\0\0"), (4, 0, "second reply"),
                        (5, 0, ""), (5, 0, "\0\1\0\0")])
        with patch.object(reload_balance, "receive", side_effect=lambda sock: next(replies)):
            commands = reload_balance.RconCommands(sock)
            self.assertEqual(commands.command("first"), "first reply")
            self.assertEqual(commands.command("second"), "second reply")
        self.assertEqual(len(sock.sent), 4)

    def test_failed_build_does_not_replace_plugins_or_gamedata(self):
        with tempfile.TemporaryDirectory() as directory:
            sm = Path(directory)
            balance = sm / "scripting" / "balance"
            balance.mkdir(parents=True)
            (sm / "scripting" / "spcomp64.exe").touch()
            (balance / "first.sp").touch()
            (balance / "second.sp").touch()
            (balance / "balance-ammo.games.txt").write_text("new gamedata")
            (sm / "plugins").mkdir()
            (sm / "gamedata").mkdir()
            plugin = sm / "plugins" / "first.smx"
            gamedata = sm / "gamedata" / "balance-ammo.txt"
            plugin.write_text("old plugin")
            gamedata.write_text("old gamedata")

            def compile_fake(args, **kwargs):
                output = Path(args[args.index("-o") + 1])
                output.write_text("new plugin")
                return type("Result", (), {"returncode": int(output.name == "second.smx"), "stdout": b""})()

            with patch.object(reload_balance, "SOURCEMOD", sm), patch.object(reload_balance.subprocess, "run", side_effect=compile_fake), redirect_stdout(io.StringIO()):
                with self.assertRaisesRegex(RuntimeError, "second.sp"):
                    reload_balance.compile_plugins()
            self.assertEqual(plugin.read_text(), "old plugin")
            self.assertEqual(gamedata.read_text(), "old gamedata")
            self.assertFalse((sm / "plugins" / "second.smx").exists())

    def test_install_failure_restores_old_files(self):
        with tempfile.TemporaryDirectory() as directory:
            stage = Path(directory)
            first, second = stage / "first", stage / "second"
            dest_first, dest_second = stage / "dest_first", stage / "dest_second"
            for path, value in [(first, "new1"), (second, "new2"), (dest_first, "old1"), (dest_second, "old2")]:
                path.write_text(value)
            real_replace = reload_balance.os.replace

            def replace(source, destination):
                if source == second:
                    raise OSError("install failure")
                return real_replace(source, destination)

            with patch.object(reload_balance.os, "replace", side_effect=replace):
                with self.assertRaisesRegex(OSError, "install failure"):
                    reload_balance.install_files([(first, dest_first), (second, dest_second)], stage)
            self.assertEqual(dest_first.read_text(), "old1")
            self.assertEqual(dest_second.read_text(), "old2")

    def test_reload_failure_with_misleading_success_is_rejected(self):
        self.check_reload_rejected("[SM] Plugin failed to reload: error.\n[SM] Plugin reloaded successfully.")

    def test_deferred_reload_is_not_reported_as_success(self):
        self.check_reload_rejected("[SM] Plugin will be reloaded on the next frame.")

    def check_reload_rejected(self, reply):
        with tempfile.TemporaryDirectory() as directory, \
             patch.object(reload_balance, "RELOAD_LOG", Path(directory) / "log"), \
             patch.object(reload_balance.getpass, "getpass", return_value="secret"), \
             patch.object(reload_balance.socket, "create_connection", return_value=Socket()), \
             patch.object(reload_balance, "receive", return_value=(1, 2, "")), \
             patch.object(reload_balance.RconCommands, "command", return_value=reply), \
             redirect_stdout(io.StringIO()):
            with self.assertRaises(RuntimeError):
                reload_balance.reload_plugins("localhost", 27015, ["example"])

    def test_status_must_be_running(self):
        with tempfile.TemporaryDirectory() as directory, \
             patch.object(reload_balance, "RELOAD_LOG", Path(directory) / "log"), \
             patch.object(reload_balance.getpass, "getpass", return_value="secret"), \
             patch.object(reload_balance.socket, "create_connection", return_value=Socket()), \
             patch.object(reload_balance, "receive", return_value=(1, 2, "")), \
             patch.object(reload_balance.RconCommands, "command", side_effect=["reloaded successfully", "Load error: failed"]), \
             redirect_stdout(io.StringIO()):
            with self.assertRaisesRegex(RuntimeError, "not confirmed running"):
                reload_balance.reload_plugins("localhost", 27015, ["example"])

    def test_unloaded_plugin_is_loaded_and_status_checked(self):
        with tempfile.TemporaryDirectory() as directory, \
             patch.object(reload_balance, "RELOAD_LOG", Path(directory) / "log"), \
             patch.object(reload_balance.getpass, "getpass", return_value="secret"), \
             patch.object(reload_balance.socket, "create_connection", return_value=Socket()), \
             patch.object(reload_balance, "receive", return_value=(1, 2, "")), \
             patch.object(reload_balance.RconCommands, "command", side_effect=["Plugin example.smx is not loaded.", "Loaded plugin example.smx successfully.", "  Filename: example.smx\n  Status: running\n"]) as command, \
             redirect_stdout(io.StringIO()):
            reload_balance.reload_plugins("localhost", 27015, ["example"])
            self.assertEqual([call.args[0] for call in command.call_args_list], [
                "sm plugins reload example.smx", "sm plugins load example.smx", "sm plugins info example.smx"])


if __name__ == "__main__":
    unittest.main()
