"""Exercise the public binaries without requiring an installed browser."""
import json
import subprocess
import os
import socket
import tempfile
import threading
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def execute(*args, lines=()):
    return subprocess.run([str(ROOT / args[0]), *args[1:]], text=True,
                          input="".join(json.dumps(line) + "\n" for line in lines),
                          capture_output=True, timeout=8)


class Transport(unittest.TestCase):
    def test_discovery_agrees(self):
        catalog = json.loads(execute("luna", "tools").stdout)
        self.assertIn("read_table", [tool["name"] for tool in catalog])
        for cmd in (("search-mcp",), ("luna", "mcp")):
            msg = lambda i, method, **params: {"jsonrpc": "2.0", "id": i, "method": method, "params": params}
            replies = execute(*cmd, lines=[msg(1, "initialize", protocolVersion="2025-11-25"),
                                          {"jsonrpc": "2.0", "method": "notifications/initialized"},
                                          [], msg(2, "tools/list"), msg(3, "tools/call", name=[]),
                                          msg(4, "ping")])
            self.assertEqual(replies.returncode, 0, replies.stderr)
            init, invalid, listed, bad, ping = map(json.loads, replies.stdout.splitlines())
            self.assertEqual(init["result"]["protocolVersion"], "2025-11-25")
            self.assertEqual(invalid["error"]["code"], -32600)
            self.assertEqual(listed["result"]["tools"], catalog)
            self.assertEqual(bad["error"]["code"], -32602)
            self.assertEqual(ping["id"], 4)

    def test_jsonl_survives_errors(self):
        result = execute("luna", "jsonl", lines=[
            {"id": 1, "tool": "absent"}, [], {"id": 3, "tool": "disconnect"}
        ])
        replies = list(map(json.loads, result.stdout.splitlines()))
        self.assertEqual(result.returncode, 1)
        self.assertEqual([r["ok"] for r in replies], [False, False, True])
        self.assertEqual(replies[2]["id"], 3)

    def test_jsonl_session_reaches_native_socket(self):
        with tempfile.TemporaryDirectory(dir="/tmp") as home:
            room = Path(home) / "Library/Application Support/Search (fixture)/Agent"
            room.mkdir(parents=True, mode=0o700)
            try:
                listener = socket.socket(socket.AF_UNIX)
            except PermissionError:
                self.skipTest("Host disallows Unix sockets")
            with listener:
                listener.bind(str(room / "agent.sock"))
                listener.listen(1)
                seen = []

                def native():
                    client, _ = listener.accept()
                    with client, client.makefile("rb") as stream:
                        for line in stream:
                            request = json.loads(line)
                            seen.append(request)
                            reply = {"n": request["n"]}
                            if request["do"] == "table":
                                reply.update(headers=["Order"], rows=[["A100"]], more=False)
                            client.sendall((json.dumps(reply) + "\n").encode())

                thread = threading.Thread(target=native, daemon=True)
                thread.start()
                lines = [{"id": 8, "tool": "read_table", "arguments": {"page": "p1", "name": "Orders"}},
                         {"id": 9, "tool": "disconnect"}]
                run = subprocess.run([str(ROOT / "luna"), "--world", "fixture", "jsonl"],
                                     input="".join(json.dumps(x) + "\n" for x in lines), text=True,
                                     capture_output=True, env={**os.environ, "HOME": home}, timeout=5)
                thread.join(2)
                self.assertEqual(run.returncode, 0, run.stderr)
                self.assertEqual([r["do"] for r in seen], ["hello", "table", "bye"])
                self.assertEqual(seen[1]["name"], "Orders")
                self.assertEqual(json.loads(run.stdout.splitlines()[0])["result"]["rows"], [["A100"]])

    def test_preflight_rejects_entire_workflow(self):
        cases = [
            [{"open": "https://example.org"}, {"click": "Pay", "read": "page"}],
            [{"open": "https://example.org"}, {"table": "Orders", "limit": 0}],
            [{"open": "https://example.org"}, {"expect": {"read": "bogus", "equals": ""}}],
            [{"open": "https://example.org"}, {"fill": {"email": 123}}],
        ]
        for steps in cases:
            run = execute("luna", "jsonl", lines=[{"id": 1, "tool": "run", "arguments": {"steps": steps}}])
            response = json.loads(run.stdout)
            self.assertFalse(response["ok"])
            self.assertEqual(response["result"]["error"]["code"], "bad_request")

    def test_shared_schema_validation(self):
        for tool, arguments in (("open_tab", {}), ("read_table", {"page": "p1", "limit": True}),
                                ("screenshot", {"page": "p1", "region": [1, 2]})):
            run = execute("luna", "jsonl", lines=[{"id": 1, "tool": tool, "arguments": arguments}])
            self.assertEqual(json.loads(run.stdout)["result"]["error"]["code"], "bad_request")

    def test_bounded_strict_records(self):
        raw = ('{"id":1,"id":2,"tool":"disconnect"}\n' +
               '{"id":3,"tool":"disconnect","arguments":{"x":1e999}}\n' +
               "x" * (1 << 20) + "\n" +
               '{"id":4,"tool":"disconnect"}\n')
        result = subprocess.run([str(ROOT / "luna"), "jsonl"], input=raw, text=True,
                                capture_output=True, timeout=8)
        replies = list(map(json.loads, result.stdout.splitlines()))
        self.assertEqual([r["ok"] for r in replies], [False, False, False, True])
        self.assertEqual(replies[-1]["id"], 4)

    def test_client_configs(self):
        cmd = [str(ROOT / "luna"), "--world", "test", "mcp"]
        for client in ("opencode", "claude", "codex"):
            out = execute("luna", "--world", "test", "config", client)
            self.assertEqual(out.returncode, 0, out.stderr)
            if client == "codex":
                import tomllib
                config = tomllib.loads(out.stdout)["mcp_servers"]["luna"]
            elif client == "claude":
                config = json.loads(out.stdout)["mcpServers"]["luna"]
            else:
                self.assertEqual(json.loads(out.stdout)["mcp"]["luna"]["command"], cmd)
                continue
            self.assertEqual([config["command"], *config["args"]], cmd)


if __name__ == "__main__":
    unittest.main()
