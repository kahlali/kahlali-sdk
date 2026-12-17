# curl

English · [繁體中文](#繁體中文)

## One-liners

No sign-in needed:

```sh
curl -s http://127.0.0.1:8080/api/v1/status/summary
curl -s http://127.0.0.1:8080/api/v1/capabilities     # features[] and unavailable[] {feature, reason, detail}
```

## Any endpoint, signed in: `cel.sh`

[`cel.sh`](cel.sh) signs in, makes one call, prints the response and the HTTP status, and signs out. The password and the token reach curl on stdin, never as command-line arguments (which other users could see in the process list).

```sh
CEL_USER=myapp CEL_PASS_FILE=~/.kahlali-myapp-pass ./cel.sh GET whoami
CEL_USER=myapp CEL_PASS_FILE=~/.kahlali-myapp-pass ./cel.sh GET status
CEL_USER=myapp CEL_PASS_FILE=~/.kahlali-myapp-pass ./cel.sh POST auth/refresh
```

```text
{"user":"myapp","role":"user","serial":"kahlali-8d13a4cc","serial_source":"install_id"}
HTTP 200
```

Write calls take a JSON body as the third argument. A call your role may not make shows the error as it is:

```sh
CEL_USER=myapp CEL_PASS_FILE=~/.kahlali-myapp-pass ./cel.sh POST net-test '{}'
# {"error":"forbidden (role=user)"}
# HTTP 403
```

## Recipes

```sh
export CEL_USER=myapp CEL_PASS_FILE=~/.kahlali-myapp-pass
./cel.sh GET capabilities                    # what this device, edition and Android version can do
./cel.sh GET managed                         # managed apps (Android only; Linux answers 404)
./cel.sh GET wifi                            # station, scan cache, hotspot; only ap_pass_set, never the password
```

Changing the managed-app list needs an `admin` or `engineer` account (`user` gets `403`):

```sh
./cel.sh PUT managed '{"pkg":"com.example.myapp"}'    # replace the list (comma-separated; each package must be installed, else HTTP 400)
./cel.sh PUT managed '{}'
# {"error":"pkg is required (send {\"pkg\":\"\"} to clear the list)","reason":"missing_pkg"}
# HTTP 400                                             nothing changed
./cel.sh PUT managed '{"pkg":""}'                     # clearing has to be explicit
```

In the container edition the host manages the network, and some features are not in that edition:

```sh
./cel.sh PUT wifi/enabled '{"value":true}'
# {"error":"managed_by_host"}
# HTTP 409
./cel.sh PUT wifi/ap '{"value":true}'
# {"error":"not_in_edition","edition":"community","feature":"hotspot",…}
# HTTP 501
```

When sign-in is locked after too many failed attempts, `cel.sh` stops with the wait time instead of retrying:

```text
sign-in locked: try again in 30 s (HTTP 429)
```

`managed` and `wifi` are console endpoints, not part of the customer contract (`openapi/openapi.json`): their fields may change between releases. See [REST usage](../../docs/en/04-rest.md#common-tasks).

Settings: `CEL_URL` (default `http://127.0.0.1:8080`; for a device on your network, first `ssh -L 8080:127.0.0.1:8080 user@192.168.10.20`), `CEL_USER` (default `admin`), `CEL_PASS_FILE` (without it, in a terminal, the password is asked for and not echoed). Account and password file: see [python-rest](../python-rest/README.md#run). Needs a POSIX shell and curl 7.55 or later.

## 繁體中文

免登入的單行指令見上（`status/summary`、`capabilities`）。[`cel.sh`](cel.sh) 會登入、呼叫一次、印出回應與 HTTP 狀態，再登出。密碼與 token 經 stdin 交給 curl，不會出現在指令列參數（其他使用者可能從程序清單看到）。寫入呼叫把 JSON 主體放在第三個參數；角色不允許的呼叫會原樣顯示錯誤（例如 `403 forbidden (role=user)`）。

常用指令見上方 Recipes：`GET capabilities`（這台／這版／這個 Android 版本能做什麼）、`GET managed`（受管應用程式，只有 Android，Linux 回 404）、`GET wifi`（熱點只回 `ap_pass_set`，不回密碼）。改受管清單要 `admin` 或 `engineer` 帳號：送 `{}` 回 `400 missing_pkg` 而且什麼都不改，清空要明確送 `{"pkg":""}`。容器版的網路由主機管理，Wi-Fi 寫入回 `409 managed_by_host`；這一版沒有的功能（例如熱點）回 `501 not_in_edition`。登入被鎖（`429`）時 `cel.sh` 會印出要等幾秒後停下，不會重試。`managed`、`wifi` 是主控台端點，不在客戶契約裡，欄位可能隨版本變動。

設定：`CEL_URL`（預設 `http://127.0.0.1:8080`；裝置在網路上時先 `ssh -L 8080:127.0.0.1:8080 user@192.168.10.20`）、`CEL_USER`（預設 `admin`）、`CEL_PASS_FILE`（沒設而且在終端機裡會問密碼，不回顯）。帳號與密碼檔見 [python-rest](../python-rest/README.md#繁體中文)。需要 POSIX shell 與 curl 7.55 以上。
