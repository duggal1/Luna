"""Native offscreen proof, not a claim of true headless or parallel workers."""
import base64
import json
import os
import signal
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import struct
import subprocess
import tempfile
import threading
import time
import uuid

from agent_tasks import Client, sv

sv.use("agent-presentation")


class Fixture(BaseHTTPRequestHandler):
    marker = uuid.uuid4().hex

    def do_GET(self):
        if self.path == "/export":
            body = b"company,role\nAcme,CFO\n"
            self.send_response(200)
            self.send_header("Content-Type", "text/csv")
            self.send_header("Content-Disposition", 'attachment; filename="prospects.csv"')
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            return
        if self.path == "/personal":
            body = b"""<!doctype html><title>Personal fixture</title>
<button onclick="this.textContent='Personal changed'">Change personal</button>"""
        elif self.path == "/saved":
            cookie = self.headers.get("Cookie", "")
            body = ("<!doctype html><title>Saved profile</title><p>" +
                    ("Saved cookie present" if f"luna_saved={self.marker}" in cookie else "Saved cookie absent") + "</p>").encode()
        elif self.path == "/cookie":
            body = ("<!doctype html><title>Isolation</title><p>" +
                    ("Personal cookie found" if "personal=fixture" in self.headers.get("Cookie", "") else "Personal cookie absent") +
                    "</p>").encode()
        else:
            body = b"""<!doctype html><title>Presentation</title>
<style>html,body{margin:0;min-height:100vh;background:#00ff00}button{position:absolute;top:150px;left:10px}</style>
<button onclick="document.documentElement.style.background='#ff0000';document.body.style.background='#ff0000';this.textContent='Changed'">Change color</button>
<a href="/export">Export CSV</a>
<label>Avatar <input type="file" id="avatar"></label><output id="receipt"></output>
<script>document.querySelector('#avatar').addEventListener('change',async e=>{document.querySelector('#receipt').textContent=await e.target.files[0].text()})</script>"""
        self.send_response(200)
        self.send_header("Content-Type", "text/html")
        if self.path == "/personal":
            self.send_header("Set-Cookie", "personal=fixture; Path=/; SameSite=Lax")
        if self.path == "/saved":
            self.send_header("Set-Cookie", f"luna_saved={self.marker}; Max-Age=3600; Path=/; SameSite=Lax")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


SWIFT_PIXEL = r"""
import AppKit
import Foundation
for path in CommandLine.arguments.dropFirst().filter({ $0 != "--" }) {
    let data = try Data(contentsOf: URL(fileURLWithPath: path))
    guard let image = NSBitmapImageRep(data: data),
          let pixel = image.colorAt(x: image.pixelsWide / 2, y: image.pixelsHigh / 2)?.usingColorSpace(NSColorSpace.deviceRGB) else {
        fatalError("Screenshot is not a readable bitmap")
    }
    print("\(pixel.redComponent) \(pixel.greenComponent) \(pixel.blueComponent)")
}
"""


def capture(client, page):
    out = client.rpc("tools/call", {"name": "screenshot", "arguments": {"page": page, "region": [0, 0, 100, 100]}})
    assert not out.get("isError"), out
    img = next(x for x in out["content"] if x["type"] == "image")
    metadata = json.loads(next(x["text"] for x in out["content"] if x["type"] == "text"))
    png = base64.b64decode(img["data"], validate=True)
    assert png[:8] == b"\x89PNG\r\n\x1a\n"
    width, height = struct.unpack(">II", png[16:24])
    assert width == metadata["width"] and height == metadata["height"] and width > 0 and height > 0
    return png


def state(client, page):
    out, error = client.tool("page_presentation", page=page)
    assert not error, out
    assert out["mode"] == "offscreen" and out["displayServerFree"] is False, out
    assert not out["intersectsScreen"] and not out["keyWindow"] and not out["mainWindow"], out
    assert out["maxAgentConnections"] == 1, out
    assert out["workerPID"] > 0 and out["hostPID"] > 0 and out["workerPID"] != out["hostPID"], out
    return out


def human_tabs():
    return {tab["id"] for tab in sv.cmd({"do": "tabs"})["tabs"] if not tab.get("bench")}


def main():
    server = ThreadingHTTPServer(("127.0.0.1", 0), Fixture)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    client = None
    try:
        sv.setup(agents=True)
        sv.launch()
        for _ in range(100):
            if Path(sv.SUPPORT, "Agent", "agent.sock").exists():
                break
            time.sleep(0.1)
        base = f"http://127.0.0.1:{server.server_port}"
        personal = sv.cmd({"do": "agents", "action": "personal-fixture", "url": base + "/personal"})
        personal_id = personal["id"]
        for _ in range(100):
            if any(t.get("id") == personal_id and not t.get("loading") and t.get("title") == "Personal fixture" for t in sv.cmd({"do": "tabs"})["tabs"]):
                break
            time.sleep(0.1)
        else:
            raise AssertionError("Personal fixture did not load")
        cookie = sv.cmd({"do": "eval", "id": personal_id, "js": "document.cookie"})
        assert "personal=fixture" in cookie["value"], cookie
        client = Client()
        request = client.send("tools/call", {"name":"list_tabs","arguments":{}})
        for _ in range(100):
            if sv.cmd({"do":"agents"}).get("state") == "asking":
                break
            time.sleep(0.1)
        sv.cmd({"do":"agents","action":"allow"})
        assert not client.answer(request).get("isError")
        tabs = human_tabs()
        listed, error = client.tool("list_tabs")
        assert not error and listed["tabs"] == [], listed
        cookie_page, error = client.tool("open_tab", url=base + "/cookie")
        assert not error, cookie_page
        cookie_read, error = client.tool("read_page", page=cookie_page["page"])
        assert not error and "Personal cookie absent" in json.dumps(cookie_read), cookie_read
        client.tool("close_tab", page=cookie_page["page"])
        opened, error = client.tool("open_tab", url=f"http://127.0.0.1:{server.server_port}/")
        assert not error, opened
        page = opened["page"]
        before = state(client, page)
        green = capture(client, page)
        changed, error = client.tool("click", page=page, element="Change color")
        assert not error, changed
        waited, error = client.tool("wait_for", page=page, text="Changed")
        assert not error and waited.get("met"), waited
        red = capture(client, page)
        after = state(client, page)
        assert before["appActive"] == after["appActive"], (before, after)
        assert human_tabs() == tabs
        # No agent page in the human registry, including the bench-only rows.
        assert not any(t.get('url', '') in (base + '/', base + '/cookie') for t in sv.cmd({'do': 'tabs'})['tabs'])
        listed, error = client.tool('list_tabs')
        assert not error and len(listed['tabs']) == 1 and listed['tabs'][0]['scope'] == 'background', listed
        with tempfile.TemporaryDirectory() as directory:
            first, second = Path(directory, "green.png"), Path(directory, "red.png")
            first.write_bytes(green)
            second.write_bytes(red)
            script = Path(directory, "pixels.swift")
            script.write_text(SWIFT_PIXEL, encoding="utf-8")
            run = subprocess.run(["swift", str(script), str(first), str(second)],
                                 capture_output=True, text=True, timeout=90)
            assert run.returncode == 0, (run.stdout, run.stderr)
            g, r = [list(map(float, line.split())) for line in run.stdout.strip().splitlines()]
            assert g[1] > .8 and g[0] < .2 and g[2] < .2, g
            assert r[0] > .8 and r[1] < .2 and r[2] < .2, r
        # Native file input receives only explicit file bytes; page confirms actual content.
        uploaded, error = client.tool("upload_file", page=page, element="css:#avatar",
                                      name="fixture.txt", data=base64.b64encode(b"upload receipt 418").decode())
        assert not error and uploaded["verified"] and uploaded["submitted"] is False, uploaded
        receipt, error = client.tool("wait_for", page=page, text="upload receipt 418")
        assert not error and receipt.get("met"), receipt
        diagnostics, error = client.tool("page_diagnostics", page=page)
        assert not error and diagnostics["viewport"]["width"] > 0 and diagnostics["navigation"] is not None, diagnostics
        # Real attachment from WebKit, not a connector or a synthetic CSV.
        import hashlib
        import shutil
        _, _ = client.tool("click", page=page, element="Export CSV")
        for _ in range(50):
            downloads, error = client.tool("list_downloads")
            assert not error, downloads
            if downloads["downloads"] and downloads["downloads"][0]["state"] != "pending":
                break
            time.sleep(.2)
        item = downloads["downloads"][0]
        assert item["state"] == "complete", item
        exported, error = client.tool("export_download", download=item["id"])
        assert not error and exported["verified"], exported
        artifact = Path(exported["path"])
        try:
            expected = b"company,role\nAcme,CFO\n"
            assert artifact.read_bytes() == expected
            assert exported["sha256"] == hashlib.sha256(expected).hexdigest()
            assert exported["bytes"] == len(expected)
        finally:
            shutil.rmtree(artifact.parent)
        denied, error = client.tool("export_download", download="00000000-0000-0000-0000-000000000000")
        assert error and denied["error"]["code"] == "unknown_download", denied
        # A guessed personal handle cannot create a lease.
        denied, error = client.tool("read_page", page="h1")
        assert error and denied["error"]["code"] == "stale_page", denied
        sv.cmd({"do": "agents", "action": "draw"})
        stale = sv.cmd({"do": "agents", "action": "click", "on": "control", "stale": True})
        assert stale.get("mode") == "background", stale
        granted = sv.cmd({"do": "agents", "action": "click", "on": "control"})
        assert granted.get("mode") == "control", granted
        shared, error = client.tool("list_tabs")
        assert not error, shared
        personal_rows = [row for row in shared["tabs"] if row.get("scope") == "control"]
        assert len(personal_rows) == 1 and personal_rows[0]["canDrive"] is True, shared
        handle = personal_rows[0]["page"]
        assert handle.startswith("h"), handle
        changed, error = client.tool("click", page=handle, element="Change personal")
        assert not error, changed
        observed = sv.cmd({"do": "eval", "id": personal_id, "js": "document.querySelector('button').textContent"})
        assert observed["value"] == "Personal changed", observed
        assert human_tabs() == tabs
        # A dead child must not make the host silently execute agent commands.
        os.kill(after["workerPID"], signal.SIGKILL)
        for _ in range(100):
            try:
                os.kill(after["workerPID"], 0)
            except ProcessLookupError:
                break
            time.sleep(0.05)
        failed, error = client.tool("open_tab", url=base + "/cookie")
        assert error, failed
        assert human_tabs() == tabs
        client.tool("disconnect")
        client.close()
        client = None

        def attach_saved(saved):
            c = Client()
            request = c.send("tools/call", {"name": "list_tabs", "arguments": {}})
            for _ in range(100):
                if sv.cmd({"do": "agents"}).get("state") == "asking":
                    break
                time.sleep(.1)
            else:
                c.close()
                raise AssertionError("Fresh profile consent did not appear")
            sv.cmd({"do": "agents", "action": "allow", "savedProfile": saved})
            result = c.answer(request)
            assert not result.get("isError"), result
            return c

        def close_and_wait(c, pid):
            c.tool("disconnect")
            c.close()
            for _ in range(100):
                try:
                    os.kill(pid, 0)
                except ProcessLookupError:
                    return
                time.sleep(.05)
            raise AssertionError("Previous profile worker did not exit")

        # Independent worker restarts. Test-only explicit native consent;
        # this does not prove the installed app keychain/UI path.
        for saved, expected in [(True, "Saved cookie absent"), (True, "Saved cookie present"), (False, "Saved cookie absent")]:
            client = attach_saved(saved)
            opened, error = client.tool("open_tab", url=base + "/saved")
            assert not error, opened
            receipt, error = client.tool("wait_for", page=opened["page"], text=expected)
            assert not error and receipt.get("met"), receipt
            presentation = state(client, opened["page"])
            assert presentation["profile"] == ("saved" if saved else "ephemeral"), presentation
            close_and_wait(client, presentation["workerPID"])
            client = None
        print(json.dumps({"savedProfileRestart":"verified by cookie oracle","mode":"offscreen", "input":"verified", "screenshotPixels":"verified",
                          "normalTabsUnchanged":True, "separateWorkerPID":True, "explicitPersonalControl":True, "workerDeathIsolated":True, "keyWindow":False, "displayServerFree":False}))
    finally:
        if client:
            try:
                client.tool("disconnect")
            finally:
                client.close()
        sv.finish()
        server.shutdown()


if __name__ == "__main__":
    main()
