#!/bin/bash
# SPDX-License-Identifier: Apache-2.0 OR MIT
# Tests for the sample clients:
#   1. Offline: the login-responses.json vectors (C --parse-token, Python json)
#   2. Live (only with CEL_URL and CEL_PASS_FILE): the C and Python clients against the same backend;
#      output fields are checked against api.json
# Usage: shell-api/tests/run.sh
#       CEL_URL=http://127.0.0.1:8080 CEL_PASS_FILE=pw shell-api/tests/run.sh
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
OUT="$(mktemp -d)"; trap 'rm -rf "$OUT"' EXIT
${CC:-cc} -O2 -Wall -Wextra -Werror -std=c11 -D_POSIX_C_SOURCE=200809L -o "$OUT/cel_client" "$HERE/c/cel_client.c"

python3 -B - "$HERE" "$OUT/cel_client" <<'PY'
import json, subprocess, sys
here, cbin = sys.argv[1], sys.argv[2]
fails = 0
for c in json.load(open(here + "/vectors/login-responses.json"))["cases"]:
    r = subprocess.run([cbin, "--parse-token"], input=c["body"].encode(), capture_output=True)
    got_c = r.stdout.decode().strip() if r.returncode == 0 else None
    try:
        o = json.loads(c["body"]); got_py = o.get("token") if isinstance(o, dict) and isinstance(o.get("token"), str) else None
    except ValueError:
        got_py = None
    for who, got in (("C", got_c), ("Python", got_py)):
        if got != c["token"]:
            fails += 1; print("  FAIL %-6s %s: want %r got %r" % (who, c["name"], c["token"], got))
print("parse-token vectors:", "ALL PASS" if not fails else "%d FAIL" % fails)
sys.exit(1 if fails else 0)
PY

if [ -n "${CEL_URL:-}" ] && [ -n "${CEL_PASS_FILE:-}" ]; then
  hostport="${CEL_URL#*://}"; hostport="${hostport%%/*}"
  CEL_HOST="${hostport%:*}" CEL_PORT="${hostport##*:}" "$OUT/cel_client" > "$OUT/c.jsonl"
  python3 -B "$HERE/python/cel_client.py" --json > "$OUT/py.jsonl"
  python3 -B - "$ROOT/openapi/api.json" "$OUT/c.jsonl" "$OUT/py.jsonl" <<'PY'
import json, sys
api = {e["path"]: e for e in json.load(open(sys.argv[1]))["endpoints"] if e["method"] == "GET"}
T = {"string": str, "integer": int, "number": (int, float), "boolean": bool, "object": dict, "array": list}
fails = 0
for f, who in ((sys.argv[2], "C"), (sys.argv[3], "Python")):
    lines = [json.loads(l) for l in open(f) if l.strip()]
    for l in lines:
        req = api[l["endpoint"]]["required"]
        bad = [k for k, t in req.items() if l["status"] != 200 or k not in l["body"] or (t != "any" and not isinstance(l["body"][k], T[t]))]
        if bad: fails += 1; print("  FAIL %s %s: %s" % (who, l["endpoint"], bad))
    if len(lines) != 3: fails += 1; print("  FAIL %s: only %d lines" % (who, len(lines)))
print("live clients:", "ALL PASS" if not fails else "%d FAIL" % fails)
sys.exit(1 if fails else 0)
PY
else
  echo "live clients: skipped (CEL_URL / CEL_PASS_FILE not set)"
fi
