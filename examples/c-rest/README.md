# c-rest

English · [繁體中文](#繁體中文)

The smallest client: C11 and POSIX sockets, no JSON library. It signs in (`POST auth/login`), then reads `whoami`, `status` and `device` with the Bearer token and prints one JSON line per call. The source is shared with the tested client in [`shell-api/c/cel_client.c`](../../shell-api/c/cel_client.c) (offline test vectors: `shell-api/tests/run.sh`); this folder only builds it.

## Build and run

```sh
make
CEL_USER=myapp CEL_PASS_FILE=~/.kahlali-myapp-pass ./cel_client
```

Output (shortened):

```text
{"endpoint": "whoami", "status": 200, "body": {"user":"myapp","role":"user","serial":"kahlali-8d13a4cc","serial_source":"install_id"}}
{"endpoint": "status", "status": 200, "body": {"ts":…,"uptime_ms":662398,…}}
{"endpoint": "device", "status": 200, "body": {"serial":"kahlali-8d13a4cc",…}}
```

Settings: `CEL_URL` (default `http://127.0.0.1:8080`; or `CEL_HOST` + `CEL_PORT`), `CEL_USER` (default `admin`), `CEL_PASS_FILE` (path to the password file), or `CEL_TOKEN` instead of user and password. How to create the account and the password file: [python-rest](../python-rest/README.md#run). Plain HTTP on the local machine only; use HTTPS (for example libcurl) on any other network.

## 繁體中文

最小的 client：C11＋POSIX socket，不用 JSON 函式庫。登入（`POST auth/login`）後帶 Bearer token 讀 `whoami`、`status`、`device`，每個呼叫印一行 JSON。原始碼與有測試的 [`shell-api/c/cel_client.c`](../../shell-api/c/cel_client.c) 共用（離線測試向量：`shell-api/tests/run.sh`），這個資料夾只負責 build。指令同上；設定：`CEL_URL`（預設 `http://127.0.0.1:8080`；或 `CEL_HOST`＋`CEL_PORT`）、`CEL_USER`（預設 `admin`）、`CEL_PASS_FILE`（密碼檔路徑），或用 `CEL_TOKEN` 代替帳密。帳號與密碼檔的建法見 [python-rest](../python-rest/README.md#繁體中文)。只示範本機明文 HTTP；其他網路請用 HTTPS（例如 libcurl）。
