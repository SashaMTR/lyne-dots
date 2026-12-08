#!/usr/bin/env python3
"""Browser remote desktop for Lyne: noVNC static files + WebSocket proxy.

wayvnc listens on 127.0.0.1:5900. This process serves noVNC on 8788 and
proxies WebSocket connections on 8789, only for the secret path token.
"""
import argparse
import asyncio
import functools
import hmac
import os
import subprocess
import threading
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlparse

import websockets


class QuietHandler(SimpleHTTPRequestHandler):
    def log_message(self, fmt, *args):
        pass


def wake_display():
    """Turn the panel back on when an authorized client connects.

    wayvnc pauses frame capture while the output is off, so an idle or
    locked machine would otherwise look dead in the browser.
    """
    try:
        subprocess.Popen(
            ["hyprctl", "dispatch", 'hl.dsp.dpms({ action = "on" })'],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            close_fds=True,
        )
    except Exception:
        pass


async def proxy(websocket, vnc_port, token):
    path = urlparse(websocket.request.path).path.strip("/")
    if not hmac.compare_digest(path, token):
        await websocket.close(1008, "forbidden")
        return
    wake_display()
    try:
        reader, writer = await asyncio.open_connection("127.0.0.1", vnc_port)
    except Exception:
        await websocket.close(1011, "wayvnc unavailable")
        return

    async def ws_to_tcp():
        try:
            async for message in websocket:
                if isinstance(message, bytes):
                    writer.write(message)
                    await writer.drain()
        finally:
            try:
                writer.close()
                await writer.wait_closed()
            except Exception:
                pass

    async def tcp_to_ws():
        try:
            while True:
                data = await reader.read(65536)
                if not data:
                    break
                await websocket.send(data)
        finally:
            try:
                await websocket.close()
            except Exception:
                pass

    await asyncio.gather(ws_to_tcp(), tcp_to_ws(), return_exceptions=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--web", required=True)
    ap.add_argument("--http-port", type=int, default=8788)
    ap.add_argument("--ws-port", type=int, default=8789)
    ap.add_argument("--vnc-port", type=int, default=5900)
    ap.add_argument("--token", required=True)
    args = ap.parse_args()

    handler = functools.partial(QuietHandler, directory=args.web)
    httpd = ThreadingHTTPServer(("0.0.0.0", args.http_port), handler)
    threading.Thread(target=httpd.serve_forever, daemon=True).start()

    async def run():
        async with websockets.serve(
            lambda ws: proxy(ws, args.vnc_port, args.token),
            "0.0.0.0",
            args.ws_port,
            compression=None,
            max_size=None,
            ping_interval=None,
        ):
            print("Lyne desktop on %d (web) and %d (ws)" % (args.http_port, args.ws_port), flush=True)
            await asyncio.Future()

    try:
        asyncio.run(run())
    except KeyboardInterrupt:
        pass
    finally:
        httpd.shutdown()


if __name__ == "__main__":
    main()
