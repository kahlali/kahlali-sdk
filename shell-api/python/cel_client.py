#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0 OR MIT
"""CelShell API 範例 client（Python，只用標準庫）。

客戶 app 跟裝置上的 CelShell 講話用同一份 /api/v1（Android 與 Linux 都一樣，契約在
openapi/openapi.json）。不需要任何 SDK：HTTP＋JSON＋Bearer token。

連線：預設 http://127.0.0.1:8080（本機）。主控台預設只接受本機與管理用網路介面的連線，不對外開。
帳密：CEL_USER（預設 admin，只為了快速開始；正式使用請建 user 角色帳號並設 CEL_USER）＋CEL_PASS_FILE（密碼檔路徑）；或直接給 CEL_TOKEN。

用法：
  CEL_PASS_FILE=/run/secrets/cel_pw python3 cel_client.py              # 印 whoami、status、device
  python3 cel_client.py --json                                         # 每個呼叫一行 JSON（測試用）
"""
import json
import os
import sys
import urllib.error
import urllib.request

BASE = os.environ.get("CEL_URL", "http://127.0.0.1:8080").rstrip("/") + "/api/v1/"


class CelError(Exception):
    def __init__(self, status, body):
        super().__init__("HTTP %s: %s" % (status, body))
        self.status, self.body = status, body


class CelClient:
    def __init__(self, base=BASE, token=None):
        self.base, self.token = base, token

    def _call(self, method, path, body=None):
        req = urllib.request.Request(self.base + path, method=method,
                                     data=None if body is None else json.dumps(body).encode())
        req.add_header("Content-Type", "application/json")
        if self.token:
            req.add_header("Authorization", "Bearer " + self.token)
        try:
            with urllib.request.urlopen(req, timeout=10) as r:
                raw = r.read()
                return r.status, (json.loads(raw) if raw else None)
        except urllib.error.HTTPError as e:
            raw = e.read()
            try:
                body = json.loads(raw) if raw else None
            except ValueError:
                body = raw.decode(errors="replace")
            raise CelError(e.code, body)

    def login(self, user, password):
        _, o = self._call("POST", "auth/login", {"user": user, "pass": password})
        self.token = o["token"]
        return o                      # {token, expires_in, user, role}

    def refresh(self):
        _, o = self._call("POST", "auth/refresh")
        self.token = o["token"]
        return o

    def get(self, path):
        return self._call("GET", path)[1]


def main():
    as_json = "--json" in sys.argv[1:]
    c = CelClient(token=os.environ.get("CEL_TOKEN"))
    if not c.token:
        pw_file = os.environ.get("CEL_PASS_FILE")
        if not pw_file:
            sys.exit("set CEL_TOKEN or CEL_PASS_FILE (a file with the password) first")
        with open(pw_file) as f:
            c.login(os.environ.get("CEL_USER", "admin"), f.read().strip())
    for path in ("whoami", "status", "device"):
        try:
            o = c.get(path)
            if as_json:
                print(json.dumps({"endpoint": path, "status": 200, "body": o}, ensure_ascii=False))
            else:
                print("%-8s %s" % (path, json.dumps(o, ensure_ascii=False)[:200]))
        except CelError as e:
            if as_json:
                print(json.dumps({"endpoint": path, "status": e.status, "body": e.body}, ensure_ascii=False))
            else:
                print("%-8s failed: %s" % (path, e))


if __name__ == "__main__":
    main()
