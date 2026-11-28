#!/usr/bin/env python3
"""Tiny local receiver for full track artists (Spotify's MPRIS only reports the first artist).

The Spicetify extension ~/.config/spicetify/Extensions/edge-nowplaying.js POSTs
{"uri", "title", "artists": [...]} here on every song change. Each valid payload is
printed as one JSON line for the dashboard to read. Listens on 127.0.0.1 only.
"""
import json
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PORT = 47836
MAX_BODY = 16 * 1024


class Handler(BaseHTTPRequestHandler):
    def _cors(self):
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "POST, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")
        self.send_header("Access-Control-Allow-Private-Network", "true")

    def do_OPTIONS(self):
        self.send_response(204)
        self._cors()
        self.end_headers()

    def do_POST(self):
        if self.path != "/nowplaying":
            self.send_response(404)
            self.end_headers()
            return
        length = int(self.headers.get("Content-Length") or 0)
        if not 0 < length <= MAX_BODY:
            self.send_response(413)
            self.end_headers()
            return
        try:
            data = json.loads(self.rfile.read(length))
            out = {
                "uri": str(data.get("uri", ""))[:200],
                "title": str(data.get("title", ""))[:300],
                "artists": [str(a)[:120] for a in data.get("artists", [])][:12],
            }
            sys.stdout.write(json.dumps(out) + "\n")
            sys.stdout.flush()
            self.send_response(204)
        except (ValueError, AttributeError, TypeError):
            self.send_response(400)
        self._cors()
        self.end_headers()

    def log_message(self, *args):  # keep stdout clean (it's the data channel)
        pass


if __name__ == "__main__":
    try:
        ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
    except (KeyboardInterrupt, BrokenPipeError):
        pass
