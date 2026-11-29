"""Exercise the public binaries without requiring an installed browser."""
import json
import subprocess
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
