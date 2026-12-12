import importlib.util
import io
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
