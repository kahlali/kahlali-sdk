#!/bin/sh
# SPDX-License-Identifier: Apache-2.0 OR MIT
# Copyright (C) 2026 Hsin-Hsien Lee
# Quick try of the Kahlali REST API with curl: sign in, call one endpoint, sign out.
#
#   CEL_PASS_FILE=path/to/password-file ./cel.sh [METHOD] [PATH] [JSON body]
#   e.g.  ./cel.sh GET status        ./cel.sh GET whoami        ./cel.sh POST auth/refresh
#
# CEL_URL (default http://127.0.0.1:8080), CEL_USER (default admin), CEL_PASS_FILE (path to a password file;
# not set and running in a terminal: the password is asked for, not echoed).
# The password and the token are passed to curl on stdin, never as command-line arguments.
set -eu
URL=${CEL_URL:-http://127.0.0.1:8080}/api/v1
USER_NAME=${CEL_USER:-admin}
METHOD=${1:-GET}; API_PATH=${2:-status}; BODY=${3:-}

if [ -n "${CEL_PASS_FILE:-}" ]; then
    PASS=$(head -n 1 "$CEL_PASS_FILE")
elif [ -t 0 ]; then
    printf 'password for %s: ' "$USER_NAME" >&2
    stty -echo; trap 'stty echo' EXIT; read -r PASS || true; stty echo; trap - EXIT; echo >&2
else
    echo "set CEL_PASS_FILE to the path of a file that holds the password" >&2; exit 2
fi
# JSON-escape the password (backslash and double quote).
PASS=$(printf '%s\n' "$PASS" | sed 's/\\/\\\\/g; s/"/\\"/g')
LOGIN=$(printf '{"user":"%s","pass":"%s"}' "$USER_NAME" "$PASS" |
        curl -sS -w '\n%{http_code}' -H 'Content-Type: application/json' --data-binary @- "$URL/auth/login")
PASS=
CODE=$(printf '%s\n' "$LOGIN" | tail -n 1)
if [ "$CODE" = 429 ]; then
    # Locked out after too many failed attempts from this address. Wait retry_after seconds; do not loop.
    WAIT=$(printf '%s\n' "$LOGIN" | head -n 1 | sed -n 's/.*"retry_after": *\([0-9]*\).*/\1/p')
    echo "sign-in locked: try again in ${WAIT:-?} s (HTTP 429)" >&2
    exit 1
fi
if [ "$CODE" != 200 ]; then
    echo "sign-in failed: HTTP $CODE $(printf '%s\n' "$LOGIN" | head -n 1)" >&2   # 401 wrong user name or password: stop
    exit 1
fi
TOKEN=$(printf '%s\n' "$LOGIN" | head -n 1 | sed -n 's/.*"token": *"\([^"]*\)".*/\1/p')

# The call. Headers come from stdin (-H @-), so the token is not visible in the process list.
if [ -n "$BODY" ]; then
    printf 'Authorization: Bearer %s\nContent-Type: application/json\n' "$TOKEN" |
        curl -sS -w '\nHTTP %{http_code}\n' -X "$METHOD" -H @- --data "$BODY" "$URL/$API_PATH"
else
    printf 'Authorization: Bearer %s\n' "$TOKEN" |
        curl -sS -w '\nHTTP %{http_code}\n' -X "$METHOD" -H @- "$URL/$API_PATH"
fi

# Sign out: the token stops working on the device.
printf 'Authorization: Bearer %s\n' "$TOKEN" | curl -sS -o /dev/null -X POST -H @- "$URL/auth/logout"
