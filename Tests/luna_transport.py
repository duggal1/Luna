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
        for cmd in (("luna-mcp",), ("luna", "mcp")):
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

    def test_modern_discovery_and_explicit_scope(self):
        meta = {"io.modelcontextprotocol/protocolVersion": "2026-07-28",
                "io.modelcontextprotocol/clientCapabilities": {}}
        def request(i, method, **params):
            return {"jsonrpc": "2.0", "id": i, "method": method, "params": {"_meta": meta, **params}}
        bad_meta = {**meta, "io.modelcontextprotocol/protocolVersion": "1900-01-01"}
        run = execute("luna", "mcp", lines=[
            request(1, "server/discover"),
            request(2, "tools/list"),
            request(3, "tools/call", name="open_tab", arguments={"url": "https://example.org"}),
            request(4, "tools/call", name="list_tabs", arguments={"session": "fake"}),
            request(5, "server/discover", _meta=bad_meta),
            request(6, "server/discover", _meta={"io.modelcontextprotocol/protocolVersion": "2026-07-28"}),
            request(7, "ping"),
            {"jsonrpc": "2.0", "id": 8, "method": "initialize", "params": {"protocolVersion": "2025-11-25"}},
            {"jsonrpc": "2.0", "id": 9, "method": "tools/list"},
        ])
        self.assertEqual(run.returncode, 0, run.stderr)
        discover, listed, unscoped, fake, unsupported, no_caps, ping, legacy, old_list = map(json.loads, run.stdout.splitlines())
        self.assertIn("2026-07-28", discover["result"]["supportedVersions"])
        self.assertEqual(discover["result"]["resultType"], "complete")
        self.assertEqual(discover["result"]["cacheScope"], "public")
        tools = {tool["name"]: tool for tool in listed["result"]["tools"]}
        self.assertIn("attach_browser", tools)
        self.assertIn("session", tools["open_tab"]["inputSchema"]["required"])
        for response in (unscoped, fake):
            self.assertEqual(json.loads(response["result"]["content"][0]["text"])["error"]["code"], "stale_session")
        self.assertEqual(unsupported["error"]["code"], -32022)
        self.assertEqual(no_caps["error"]["code"], -32602)
        self.assertEqual(ping["error"]["code"], -32601)
        self.assertEqual(legacy["result"]["protocolVersion"], "2025-11-25")
        self.assertNotIn("attach_browser", {tool["name"] for tool in old_list["result"]["tools"]})

    def test_modern_native_session(self):
        with tempfile.TemporaryDirectory(dir="/tmp") as home:
            room = Path(home) / "Library/Application Support/Search (modern)/Agent"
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
                    peer, _ = listener.accept()
                    with peer, peer.makefile("rb") as stream:
                        for line in stream:
                            request = json.loads(line)
                            seen.append(request["do"])
                            reply = {"n": request["n"]}
                            if request["do"] == "status":
                                reply["allowed"] = True
                            if request["do"] == "tabs":
                                reply["tabs"] = []
                            peer.sendall((json.dumps(reply) + "\n").encode())
                thread = threading.Thread(target=native, daemon=True)
                thread.start()
                p = subprocess.Popen([str(ROOT / "luna"), "--world", "modern", "mcp"],
                    stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
                    env={**os.environ, "HOME": home})
                try:
                    meta = {"io.modelcontextprotocol/protocolVersion": "2026-07-28", "io.modelcontextprotocol/clientCapabilities": {}}
                    def call(i, name, **args):
                        p.stdin.write(json.dumps({"jsonrpc":"2.0", "id":i, "method":"tools/call",
                            "params":{"_meta":meta, "name":name, "arguments":args}}) + "\n")
                        p.stdin.flush()
                        response = json.loads(p.stdout.readline())["result"]
                        return json.loads(response["content"][0]["text"])
                    attached = call(1, "attach_browser")
                    token = attached["session"]
                    self.assertTrue(attached["status"]["allowed"])
                    self.assertEqual(call(2, "attach_browser")["error"]["code"], "busy")
                    self.assertEqual(call(3, "list_tabs", session="wrong")["error"]["code"], "stale_session")
                    self.assertEqual(call(4, "list_tabs", session=token)["tabs"], [])
                    self.assertTrue(call(5, "disconnect", session=token)["disconnected"])
                    self.assertEqual(call(6, "list_tabs", session=token)["error"]["code"], "stale_session")
                    p.stdin.close()
                    p.wait(timeout=5)
                    self.assertEqual(p.returncode, 0)
                    self.assertEqual(seen, ["hello", "status", "tabs", "bye"])
                finally:
                    if p.poll() is None:
                        p.kill()
                    p.wait(timeout=5)
                    p.stdout.close()
                    p.stderr.close()

    def test_unverified_form_stops_before_submission(self):
        import sys
        from unittest.mock import patch
        sys.path.insert(0, str(ROOT))
        from luna_agent import bridge
        for field, value, reply in (("Email", "a@example.test", {"verified": False}),
                                    ("Terms", True, {"changed": True}),
                                    ("Terms", True, {"on": False, "verified": False})):
            with patch.object(bridge.search, "ask", return_value=reply) as ask:
                out = bridge.call("fill", {"page": "p1", "fields": {field: value}, "then": "Submit"})
                self.assertTrue(out["isError"], out)
                self.assertEqual(json.loads(out["content"][0]["text"])["error"]["code"], "unverified")
                self.assertEqual(ask.call_count, 1)
                self.assertNotEqual(ask.call_args.args[0]["do"], "click")
        with patch.object(bridge.search, "ask") as ask:
            out = bridge.call("fill", {"page": "p1", "fields": {"Terms": True}, "submit": True})
            self.assertTrue(out["isError"])
            ask.assert_not_called()

    def test_run_does_not_continue_after_unsettled_action(self):
        import sys
        from unittest.mock import patch
        sys.path.insert(0, str(ROOT))
        from luna_agent import bridge
        for step, code in (({"go": "https://example.test"}, "navigation_incomplete"),
                           ({"click": "Submit"}, "effect_unknown"),
                           ({"fill": {"Email": "a@example.test"}, "submit": True}, "effect_unknown")):
            with patch.object(bridge.search, "ask", return_value={"page": "p1", "timeout": True, "verified": True}) as ask:
                out = bridge.call("run", {"page": "p1", "steps": [step, {"click": "Next"}]})
                self.assertTrue(out["isError"], out)
                record = json.loads(out["content"][0]["text"])
                self.assertEqual(record["error"]["code"], code)
                self.assertEqual(record["step"], 0)
                self.assertEqual(ask.call_count, 1)

    def test_upload_rejects_local_paths_and_malformed_bytes(self):
        import sys
        from unittest.mock import patch
        sys.path.insert(0, str(ROOT))
        from luna_agent import bridge
        for name, data in (("../secret", "YQ=="), ("file.txt", "!"), ("file.txt", "A"*699056)):
            with patch.object(bridge.search, "ask") as ask:
                result = bridge.call("upload_file", {"page": "p1", "element": "css:#file", "name": name, "data": data})
                self.assertTrue(result["isError"])
                ask.assert_not_called()
        with patch.object(bridge.search, "ask", return_value={"selected": True}) as ask:
            result = bridge.call("upload_file", {"page": "p1", "element": "css:#file", "name": "file.txt", "data": "YQ=="})
            self.assertFalse(result.get("isError", False))
            self.assertEqual(ask.call_args.args[0]["do"], "upload")
            self.assertEqual(ask.call_args.args[0]["find"], {"css": "#file"})

    def test_download_integrity_and_scope(self):
        import base64
        import hashlib
        import sys
        from unittest.mock import patch
        sys.path.insert(0, str(ROOT))
        from luna_agent import bridge
        ident = "12345678-1234-1234-1234-123456789abc"
        payload = b"company,role\nAcme,CFO\n"
        row = {"id": ident, "state": "complete", "name": "../../prospects.csv",
               "bytes": len(payload), "sha256": hashlib.sha256(payload).hexdigest()}
        part = {"download": ident, "offset": 0, "data": base64.b64encode(payload).decode()}
        with patch.object(bridge.search, "ask", side_effect=[{"downloads": [row]}, part]):
            result = bridge.tool_export_download({"download": ident})
            path = Path(result["path"])
            try:
                self.assertEqual(path.read_bytes(), payload)
                self.assertEqual(result["sha256"], row["sha256"])
                self.assertEqual(path.stat().st_mode & 0o777, 0o600)
                self.assertEqual(path.parent.stat().st_mode & 0o777, 0o700)
            finally:
                path.unlink()
                path.parent.rmdir()
        for replies, code in (([{"downloads": []}], "unknown_download"),
                              ([{"downloads": [{**row, "state": "pending"}]}], "download_incomplete"),
                              ([{"downloads": [{**row, "sha256": "0"*64}]}, part], "artifact_invalid"),
                              ([{"downloads": [row]}, {**part, "offset": 1}], "artifact_invalid")):
            with patch.object(bridge.search, "ask", side_effect=replies):
                result = bridge.call("export_download", {"download": ident})
                self.assertTrue(result["isError"])
                self.assertEqual(json.loads(result["content"][0]["text"])["error"]["code"], code)

    def test_open_and_press_stop_after_failure(self):
        import sys
        from unittest.mock import patch
        sys.path.insert(0, str(ROOT))
        from luna_agent import bridge
        for step, code in (({"open": "https://example.test"}, "navigation_incomplete"),
                           ({"press": "Enter"}, "effect_unknown"),
                           ({"back": True}, "navigation_incomplete")):
            with patch.object(bridge.search, "ask", return_value={"page": "p1", "failure": "navigation failed"}) as ask:
                out = bridge.call("run", {"page": "p1", "steps": [step, {"click": "Next"}]})
                self.assertTrue(out["isError"], out)
                self.assertEqual(json.loads(out["content"][0]["text"])["error"]["code"], code)
                self.assertEqual(ask.call_count, 1)

    def test_refresh_preflight_and_discovery(self):
        catalog = json.loads(execute("luna", "tools").stdout)
        self.assertIn("refresh_page", {tool["name"] for tool in catalog})
        result = execute("luna", "jsonl", lines=[{"id": 1, "tool": "run",
            "arguments": {"steps": [{"open": "https://example.org"}, {"refresh": False}]}}])
        self.assertEqual(json.loads(result.stdout)["result"]["error"]["code"], "bad_request")
        result = execute("luna", "jsonl", lines=[{"id": 2, "tool": "refresh_page", "arguments": {}}])
        self.assertEqual(json.loads(result.stdout)["result"]["error"]["code"], "bad_request")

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
