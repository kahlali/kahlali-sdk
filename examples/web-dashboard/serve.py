#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0 OR MIT
# Copyright (C) 2026 Hsin-Hsien Lee
"""Serve the dashboard page and forward /api/v1/ to the device, so the page and the API share one origin.

The device console sends no CORS headers, so a page from another origin cannot call it. This small
same-origin proxy is the usual answer during development (in production, serve the page from the same
origin as the API or put both behind one reverse proxy). Python 3.8+, standard library only.

  CEL_URL   device console, default http://127.0.0.1:8080 (on the host, or through an SSH tunnel)
  --port    where this server listens, default 8000 (always 127.0.0.1)
"""
import argparse
import http.client
import http.server
import os
import sys
import urllib.parse

HERE = os.path.dirname(os.path.abspath(__file__))
FILES = {"/": ("index.html", "text/html; charset=utf-8"),
         "/index.html": ("index.html", "text/html; charset=utf-8"),
         "/app.js": ("app.js", "text/javascript; charset=utf-8")}
# Request headers passed to the device, and response headers passed back. Everything else is dropped.
FORWARD_REQ = ("authorization", "content-type", "accept", "cookie")
FORWARD_RESP = ("content-type", "cache-control", "set-cookie")


class Handler(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    target = None   # urllib.parse result of CEL_URL

    def log_message(self, fmt, *args):
        sys.stderr.write("%s %s\n" % (self.command, self.path if "token" not in self.path else "(hidden)"))

    def _static(self):
        name, ctype = FILES.get(self.path.split("?", 1)[0], (None, None))
        if not name:
            self.send_error(404)
            return
        with open(os.path.join(HERE, name), "rb") as f:
            body = f.read()
        self.send_response(200)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def _proxy(self):
        n = int(self.headers.get("Content-Length") or 0)
        body = self.rfile.read(n) if n else None
        hdrs = {k: v for k, v in self.headers.items() if k.lower() in FORWARD_REQ}
        conn = http.client.HTTPConnection(self.target.hostname, self.target.port or 80, timeout=3600)
        try:
            conn.request(self.command, self.path, body=body, headers=hdrs)
            r = conn.getresponse()
        except OSError as e:
            msg = ('{"error":"device unreachable: %s"}' % type(e).__name__).encode()
            self.send_response(502)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(msg)))
            self.end_headers()
            self.wfile.write(msg)
            return
        self.send_response(r.status)
        for k, v in r.getheaders():
            if k.lower() in FORWARD_RESP:
                self.send_header(k, v)
        if (r.getheader("Content-Type") or "").startswith("text/event-stream"):
            # Server-sent events: pass each chunk on as it arrives.
            self.send_header("Connection", "close")
            self.end_headers()
            self.close_connection = True
            try:
                while True:
                    chunk = r.read1(65536)
                    if not chunk:
                        break
                    self.wfile.write(chunk)
                    self.wfile.flush()
            except OSError:
                pass        # the browser went away
            finally:
                conn.close()
            return
        data = r.read()
        conn.close()
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def _route(self):
        if self.path.startswith("/api/v1/"):
            self._proxy()
        elif self.command == "GET":
            self._static()
        else:
            self.send_error(405)

    do_GET = do_POST = do_PUT = do_DELETE = _route


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--port", type=int, default=8000)
    a = ap.parse_args()
    url = urllib.parse.urlparse(os.environ.get("CEL_URL", "http://127.0.0.1:8080"))
    if url.scheme != "http" or not url.hostname:
        sys.exit("CEL_URL must look like http://127.0.0.1:8080")
    Handler.target = url
    srv = http.server.ThreadingHTTPServer(("127.0.0.1", a.port), Handler)
    print("Dashboard: http://127.0.0.1:%d  (API forwarded to %s://%s:%s)" % (a.port, url.scheme, url.hostname, url.port or 80), flush=True)
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
