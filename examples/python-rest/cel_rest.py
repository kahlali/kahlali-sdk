#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0 OR MIT
# Copyright (C) 2026 Hsin-Hsien Lee
"""Kahlali REST example: sign in, read status and capabilities, managed apps, Wi-Fi, renew the token, sign out.
Python 3.8+, standard library only.

Settings come from the environment (nothing is hard-coded):
  CEL_URL        device console, default http://127.0.0.1:8080
  CEL_USER       account name, default "admin" (use your app's own user-role account)
  CEL_PASS_FILE  path to a file whose first line is the password (not on the command line, not in a variable).
                 Not set and running in a terminal: the password is asked for (not echoed).

  python3 cel_rest.py               read-only tour
  python3 cel_rest.py --write-demo  also shows the managed-app write rules (needs an admin or engineer account)
"""
import getpass
import json
import os
import sys
import time
import urllib.error
import urllib.request


class CelError(Exception):
    """An HTTP error from the device: .status (int) and .body (dict, usually {"error": "..."})."""

    def __init__(self, status, body):
        super().__init__("HTTP %s %s" % (status, body))
        self.status, self.body = status, body

    @property
    def error(self):
        return self.body.get("error") if isinstance(self.body, dict) else None

    @property
    def reason(self):
        """Fixed reason code (e.g. not_in_edition, missing_pkg) when the device sends one; branch on this, not on the text."""
        return self.body.get("reason") if isinstance(self.body, dict) else None


class Cel:
    def __init__(self, url):
        self.base = url.rstrip("/") + "/api/v1/"
        self.token = None
        self.expires_at = 0.0        # time.monotonic() when the token expires

    def call(self, method, path, body=None):
        req = urllib.request.Request(self.base + path, method=method,
                                     data=None if body is None else json.dumps(body).encode())
        req.add_header("Content-Type", "application/json")
        if self.token:
            req.add_header("Authorization", "Bearer " + self.token)
        try:
            with urllib.request.urlopen(req, timeout=10) as r:
                raw = r.read()
                return json.loads(raw) if raw else None      # 204 (sign-out) has no body
        except urllib.error.HTTPError as e:
            raw = e.read()
            try:
                body = json.loads(raw) if raw else {}
            except ValueError:
                body = {"error": raw.decode(errors="replace")}
            raise CelError(e.code, body)

    def _keep(self, o):
        self.token = o["token"]
        self.expires_at = time.monotonic() + o["expires_in"]

    def login(self, user, password, max_wait_s=60):
        """Sign in. 401 = wrong user name or password: stop, do not retry (retrying leads to a lock-out).
        429 = this address is locked out for retry_after seconds: wait once if that is short, otherwise give up."""
        for attempt in (1, 2):
            try:
                o = self.call("POST", "auth/login", {"user": user, "pass": password})
                self._keep(o)
                return o
            except CelError as e:
                wait = e.body.get("retry_after") if e.status == 429 and isinstance(e.body, dict) else None
                if not isinstance(wait, int) or attempt == 2 or wait > max_wait_s:
                    raise
                print("sign-in locked for %d s; waiting once" % wait, file=sys.stderr)
                time.sleep(wait + 1)

    def refresh(self):
        """Exchange the current (not yet expired) token for a new one."""
        self._keep(self.call("POST", "auth/refresh"))

    def refresh_if_needed(self, margin_s=600):
        """Call this before requests in a long-running program: renews when less than margin_s is left."""
        if self.token and self.expires_at - time.monotonic() < margin_s:
            self.refresh()

    def get(self, path):
        self.refresh_if_needed()
        return self.call("GET", path)

    def put(self, path, body):
        self.refresh_if_needed()
        return self.call("PUT", path, body)

    def logout(self):
        """The device revokes this token (204); any later call with it gets 401."""
        self.call("POST", "auth/logout")
        self.token = None

    # ── capabilities ──
    def capabilities(self):
        """What this device can do: platform, features[], unavailable[] {feature, reason, detail, min_api?}.
        Ask once at start-up and hide what is unavailable, instead of guessing from the Android version."""
        return self.call("GET", "capabilities")             # no sign-in needed

    # ── managed apps (console endpoint, Android only; see the README) ──
    def managed(self):
        return self.get("managed")

    def set_managed(self, packages):
        """Replace the managed-app list. Never send {}: that is rejected (400 missing_pkg) and changes nothing."""
        if not packages:
            raise ValueError("use clear_managed() to clear the list")
        return self.put("managed", {"pkg": ",".join(packages)})

    def clear_managed(self):
        """Clearing has to be explicit: {"pkg": ""}."""
        return self.put("managed", {"pkg": ""})

    # ── Wi-Fi (console endpoint) ──
    def wifi(self):
        """sta, scan, ap. The hotspot password is never returned, only ap.ap_pass_set (true/false)."""
        return self.get("wifi")


# What to tell the person running the program, by error string (the device sends these as {"error": ...}).
HINTS = {
    "password_change_required": "this account must set a new password first: sign in to the console",
    "setup_in_progress": "first-time setup is not finished: complete the setup wizard in the console",
    "license_not_accepted": "first-time setup is not finished: complete the setup wizard in the console",
    "managed_by_host": "the container host manages this: change it on the host",
    "not_in_edition": "this edition does not include it: hide the feature",
}


def explain(e):
    hint = HINTS.get(e.error) or ("this account's role may not do that" if (e.error or "").startswith("forbidden") else "")
    return "HTTP %d %s%s" % (e.status, e.reason or e.error, " (%s)" % hint if hint else "")


def read_password(user):
    pw_file = os.environ.get("CEL_PASS_FILE")
    if pw_file:
        with open(pw_file, encoding="utf-8") as f:
            return f.readline().rstrip("\r\n")
    if sys.stdin.isatty():
        return getpass.getpass("password for %s: " % user)
    sys.exit("set CEL_PASS_FILE to the path of a file that holds the password")


def main():
    try:
        tour()
    except CelError as e:
        sys.exit("stopped: " + explain(e))


def tour():
    write_demo = "--write-demo" in sys.argv[1:]
    url = os.environ.get("CEL_URL", "http://127.0.0.1:8080")
    user = os.environ.get("CEL_USER", "admin")
    password = read_password(user)

    dev = Cel(url)
    try:
        o = dev.login(user, password)
    except CelError as e:
        # 401 = wrong user name or password; 429 = still locked (retry_after seconds)
        sys.exit("sign-in failed: HTTP %d %s" % (e.status, e.error))
    finally:
        password = None
    print("signed in as %s (role %s), token valid for %d s" % (o["user"], o["role"], o["expires_in"]))

    who = dev.get("whoami")
    print("whoami: user=%s role=%s serial=%s" % (who["user"], who["role"], who["serial"]))
    d = dev.get("device")
    print("device: %s %s, version %s, API level %d" % (d["manufacturer"], d["model"], d["version"], d["api_level"]))
    s = dev.get("status")
    temp = "%s C" % s["temp_c"] if s["temp_c"] >= 0 else "not available"   # -1: no CPU temperature sensor (common in containers)
    print("status: uptime %d s, CPU %s %%, temperature %s" % (s["uptime_ms"] // 1000, s["cpu_pct"], temp))

    caps = dev.capabilities()
    print("capabilities: platform=%s features=%s" % (caps["platform"], ",".join(caps["features"]) or "-"))
    for u in caps["unavailable"]:
        print("  unavailable: %s (%s)%s" % (u.get("feature"), u.get("reason"),
                                            " needs API %s" % u["min_api"] if "min_api" in u else ""))

    try:
        m = dev.managed()
        print("managed apps: %s (foreground %s)" % (",".join(p["pkg"] for p in m["packages"]) or "-", m["foreground"]))
    except CelError as e:
        if e.status != 404:                           # 404 = this platform has no managed-app list (Linux)
            raise
        print("managed apps: not on this platform")
        m = None

    if write_demo and m is not None:
        try:
            dev.put("managed", {})                    # wrong on purpose: an empty body must not clear the list
        except CelError as e:
            print("PUT managed {}: HTTP %d reason=%s (nothing changed)" % (e.status, e.reason or e.error))
        current = [p["pkg"] for p in m["packages"]]
        if current:
            r = dev.set_managed(current)              # writes the same list back: no change on the device
            print("PUT managed (same list): reboot_required=%s" % r["reboot_required"])

    w = dev.wifi()
    ap = w["ap"]
    print("wifi: enabled=%s connected=%s; hotspot on=%s password set=%s" % (
        w["sta"].get("enabled"), w["sta"].get("connected"), ap.get("ap_on"), ap.get("ap_pass_set")))

    old = dev.token
    dev.refresh()
    print("token renewed: %s" % ("new token received" if dev.token != old else "same token"))
    print("status with the new token: uptime %d s" % (dev.get("status")["uptime_ms"] // 1000))

    signed_out = dev.token
    dev.logout()
    dev.token = signed_out                            # on purpose: try the revoked token once
    try:
        dev.call("GET", "status")
    except CelError as e:
        print("after sign-out: HTTP %d %s (expected 401)" % (e.status, e.error))
    finally:
        dev.token = None


if __name__ == "__main__":
    main()
