"""UI kit · cdp.py — minimalan DevTools (CDP) klijent za Edge headless, samo stdlib.

Zašto: `msedge --screenshot` pali novi Edge za svaku sliku (~35 s na ovom laptopu). Ovdje se
Edge upali JEDNOM (headless, bez prozora i zvuka) i ostaje živ u pozadini; svaki render otvori
svoj tab, učita stranicu jednom i za frejmove samo pomjera vrijeme (MM.seek(t)) → ~0.3 s/frejm.
Više sesija smije istovremeno koristiti isti Edge (svaka ima svoj tab).

  python cdp.py --status     # radi li dijeljeni Edge
  python cdp.py --close      # ugasi ga
"""
from __future__ import annotations

import base64
import json
import os
import socket
import struct
import subprocess
import sys
import tempfile
import time
import urllib.request
from pathlib import Path

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")

EDGE = [
    Path(os.environ.get("ProgramFiles(x86)", r"C:\Program Files (x86)")) / "Microsoft/Edge/Application/msedge.exe",
    Path(os.environ.get("ProgramFiles", r"C:\Program Files")) / "Microsoft/Edge/Application/msedge.exe",
]
STATE = Path(tempfile.gettempdir()) / "mm_ui_kit_edge.json"


def _edge() -> Path:
    for p in EDGE:
        if p.exists():
            return p
    sys.exit("Edge (msedge.exe) nije pronađen.")


def _http_json(port: int, path: str, method: str = "GET", timeout: float = 5):
    req = urllib.request.Request(f"http://127.0.0.1:{port}{path}", method=method)
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.loads(r.read().decode("utf-8"))


def _alive(port: int) -> bool:
    try:
        _http_json(port, "/json/version", timeout=2)
        return True
    except Exception:
        return False


def browser_port(start: bool = True) -> int | None:
    """Port dijeljenog headless Edgea; upali ga ako ne radi."""
    if STATE.exists():
        try:
            st = json.loads(STATE.read_text())
            if _alive(int(st["port"])):
                return int(st["port"])
        except Exception:
            pass
    if not start:
        return None
    profile = tempfile.mkdtemp(prefix="mm_ui_kit_edge_profile_")
    cmd = [str(_edge()), "--headless=new", "--disable-gpu", "--hide-scrollbars", "--no-first-run",
           "--no-default-browser-check", "--disable-extensions", "--mute-audio",
           "--disable-background-timer-throttling", "--disable-renderer-backgrounding",
           "--disable-backgrounding-occluded-windows", "--remote-debugging-port=0",
           "--remote-allow-origins=*", f"--user-data-dir={profile}", "about:blank"]
    flags = 0
    if os.name == "nt":
        flags = subprocess.CREATE_NO_WINDOW | subprocess.DETACHED_PROCESS | subprocess.CREATE_NEW_PROCESS_GROUP
    proc = subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, creationflags=flags)
    port_file = Path(profile) / "DevToolsActivePort"
    t0 = time.time()
    while time.time() - t0 < 120:
        if port_file.exists():
            txt = port_file.read_text().split()
            if txt:
                port = int(txt[0])
                if _alive(port):
                    STATE.write_text(json.dumps({"port": port, "pid": proc.pid, "profile": profile}))
                    return port
        time.sleep(0.3)
    proc.kill()
    raise RuntimeError("Edge headless se nije upalio za 120 s")


def close_browser() -> None:
    if not STATE.exists():
        print("Nema dijeljenog Edgea.")
        return
    st = json.loads(STATE.read_text())
    try:
        if os.name == "nt":
            subprocess.run(["taskkill", "/PID", str(st["pid"]), "/T", "/F"], capture_output=True)
        else:
            os.kill(int(st["pid"]), 9)
    finally:
        STATE.unlink(missing_ok=True)
    print("Edge ugašen.")


class WS:
    """Najjednostavniji WebSocket klijent (tekstualni frejmovi, maskiran)."""

    def __init__(self, url: str):
        assert url.startswith("ws://")
        hostport, path = url[5:].split("/", 1)
        host, port = hostport.split(":")
        self.sock = socket.create_connection((host, int(port)), timeout=60)
        key = base64.b64encode(os.urandom(16)).decode()
        req = (f"GET /{path} HTTP/1.1\r\nHost: {hostport}\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n"
               f"Sec-WebSocket-Key: {key}\r\nSec-WebSocket-Version: 13\r\n\r\n")
        self.sock.sendall(req.encode())
        buf = b""
        while b"\r\n\r\n" not in buf:
            chunk = self.sock.recv(4096)
            if not chunk:
                raise RuntimeError("WS handshake prekinut")
            buf += chunk
        head, self.rest = buf.split(b"\r\n\r\n", 1)
        if b" 101 " not in head.split(b"\r\n")[0]:
            raise RuntimeError("WS handshake: " + head.decode(errors="replace"))

    def _recv_exact(self, n: int) -> bytes:
        out = b""
        if self.rest:
            out, self.rest = self.rest[:n], self.rest[n:]
        while len(out) < n:
            chunk = self.sock.recv(max(65536, n - len(out)))
            if not chunk:
                raise RuntimeError("WS zatvoren")
            out += chunk
        if len(out) > n:
            self.rest = out[n:] + self.rest
            out = out[:n]
        return out

    def send(self, text: str) -> None:
        data = text.encode("utf-8")
        hdr = bytearray([0x81])
        n = len(data)
        if n < 126:
            hdr.append(0x80 | n)
        elif n < 65536:
            hdr.append(0x80 | 126)
            hdr += struct.pack(">H", n)
        else:
            hdr.append(0x80 | 127)
            hdr += struct.pack(">Q", n)
        mask = os.urandom(4)
        hdr += mask
        masked = bytes(b ^ mask[i % 4] for i, b in enumerate(data))
        self.sock.sendall(bytes(hdr) + masked)

    def recv(self) -> str:
        parts = []
        while True:
            b1, b2 = self._recv_exact(2)
            fin, op = b1 & 0x80, b1 & 0x0F
            n = b2 & 0x7F
            if n == 126:
                n = struct.unpack(">H", self._recv_exact(2))[0]
            elif n == 127:
                n = struct.unpack(">Q", self._recv_exact(8))[0]
            if b2 & 0x80:
                mask = self._recv_exact(4)
                payload = bytes(b ^ mask[i % 4] for i, b in enumerate(self._recv_exact(n)))
            else:
                payload = self._recv_exact(n)
            if op == 0x8:
                raise RuntimeError("WS close")
            if op == 0x9:  # ping
                continue
            parts.append(payload)
            if fin:
                return b"".join(parts).decode("utf-8")

    def close(self) -> None:
        try:
            self.sock.close()
        except Exception:
            pass


class Tab:
    """Jedan tab u dijeljenom Edgeu."""

    def __init__(self, port: int):
        self.port = port
        try:
            info = _http_json(port, "/json/new?about:blank", method="PUT")
        except Exception:
            info = _http_json(port, "/json/new?about:blank")
        self.id = info["id"]
        self.ws = WS(info["webSocketDebuggerUrl"])
        self.msg_id = 0

    def call(self, method: str, params: dict | None = None, timeout: float = 60):
        self.msg_id += 1
        mid = self.msg_id
        self.ws.send(json.dumps({"id": mid, "method": method, "params": params or {}}))
        t0 = time.time()
        while True:
            msg = json.loads(self.ws.recv())
            if msg.get("id") == mid:
                if "error" in msg:
                    raise RuntimeError(f"{method}: {msg['error']}")
                return msg.get("result", {})
            if time.time() - t0 > timeout:
                raise TimeoutError(method)

    def eval(self, expr: str, await_promise: bool = True):
        r = self.call("Runtime.evaluate", {"expression": expr, "awaitPromise": await_promise, "returnByValue": True})
        if "exceptionDetails" in r:
            raise RuntimeError("JS: " + json.dumps(r["exceptionDetails"])[:600])
        return r.get("result", {}).get("value")

    def viewport(self, w: int, h: float, dsf: float) -> None:
        self.call("Emulation.setDeviceMetricsOverride",
                  {"width": int(w), "height": int(round(h)), "deviceScaleFactor": dsf, "mobile": False})

    def open(self, url: str, timeout: float = 60) -> None:
        self.call("Page.enable")
        self.call("Runtime.enable")
        self.call("Page.navigate", {"url": url})
        t0 = time.time()
        while time.time() - t0 < timeout:
            time.sleep(0.15)
            try:
                if self.eval("window.__mmReady === true", await_promise=False):
                    return
                err = self.eval("window.__mmError || null", await_promise=False)
                if err:
                    raise RuntimeError("Stranica: " + str(err))
            except RuntimeError as e:
                if "Stranica" in str(e):
                    raise
        raise TimeoutError("Stranica nije postala spremna (window.__mmReady): " + url)

    def screenshot(self, path: Path) -> None:
        r = self.call("Page.captureScreenshot", {"format": "png", "fromSurface": True})
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(base64.b64decode(r["data"]))

    def close(self) -> None:
        self.ws.close()
        try:
            urllib.request.urlopen(f"http://127.0.0.1:{self.port}/json/close/{self.id}", timeout=5).read()
        except Exception:
            pass


if __name__ == "__main__":
    if "--close" in sys.argv:
        close_browser()
    elif "--status" in sys.argv:
        p = browser_port(start=False)
        print(f"Edge radi na portu {p}" if p else "Edge ne radi.")
    else:
        print(__doc__)
