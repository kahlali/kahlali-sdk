# python-rest

English · [繁體中文](#繁體中文)

Sign in, read `whoami`, `device`, `status` and `capabilities`, list the managed apps, read Wi-Fi, renew the token, sign out, and see the 401 that the revoked token gets. Python 3.8 or later, standard library only: [`cel_rest.py`](cel_rest.py). The `Cel` class in it (`login`, `refresh`, `refresh_if_needed`, `get`, `put`, `logout`, `capabilities`, `managed`, `set_managed`, `clear_managed`, `wifi`, `CelError`) is meant to be copied into your own program.

## Run

You need the device console at `CEL_URL` (default `http://127.0.0.1:8080`: on the RUBIK Pi host, or through `ssh -L 8080:127.0.0.1:8080 <host>`) and an account. Create one for your program in the console (**System › Accounts & sign-in**, role `user`) and put its password in a file only you can read:

```sh
# store the password without echoing it and without leaving it in the shell history
(umask 077; stty -echo; printf 'password: '; read -r P; stty echo; echo; printf '%s\n' "$P" > ~/.kahlali-myapp-pass)
CEL_USER=myapp CEL_PASS_FILE=~/.kahlali-myapp-pass python3 cel_rest.py
```

Without `CEL_PASS_FILE`, in a terminal, the program asks for the password (not echoed). It never prints the password or the token.

Output (values differ):

```text
signed in as myapp (role user), token valid for 43200 s
whoami: user=myapp role=user serial=kahlali-8d13a4cc
device: <manufacturer> <model>, version <build version>, API level 1
status: uptime 647 s, CPU 28 %, temperature 51.3 C
capabilities: platform=android features=…
  unavailable: mobile (hardware_missing)
managed apps: com.example.myapp (foreground com.example.myapp)
wifi: enabled=False connected=False; hotspot on=False password set=True
token renewed: new token received
status with the new token: uptime 647 s
after sign-out: HTTP 401 unauthorized (expected 401)
```

`<build version>` is the image's build version string as `GET device` returns it in `version`; print it as is, do not parse it. `API level 1` is the device's customer API level (`api_level` in `GET device`): a whole number that only ever increases, going up when endpoints or fields for apps are added. To know whether a device has an endpoint your program needs, compare `api_level`, not `version`.

| Variable | Default | |
|---|---|---|
| `CEL_URL` | `http://127.0.0.1:8080` | Device console |
| `CEL_USER` | `admin` | Account; use your program's own `user` account |
| `CEL_PASS_FILE` | (asked for in a terminal) | Path to a file whose first line is the password |

To try it against a device on your network, tunnel the console port first (it listens on `127.0.0.1` only): `ssh -L 8080:127.0.0.1:8080 user@192.168.10.20`, then use the default `CEL_URL`.

## What it shows

| Part | Endpoint | Notes |
|---|---|---|
| Sign in | `POST auth/login` | `401` = wrong user name or password: stop, do not retry. `429` = this address is locked out: the body has `retry_after` (seconds). `login()` waits once when that is 60 s or less, otherwise it gives up |
| Status | `GET whoami`, `device`, `status` | Use only the fields the contract lists as always present; ignore the rest |
| Capabilities | `GET capabilities` (no sign-in needed) | `features[]` and `unavailable[]` with `feature`, `reason` (a fixed code such as `hardware_missing`, `not_in_edition`, `host_managed`) and `detail`. Ask once at start-up |
| Managed apps | `GET managed`, `PUT managed` | Console endpoint, Android only (Linux answers `404`). Writing needs an `admin` or `engineer` account (`user` gets `403`), and every package in the list must be installed (`400 package not installed` otherwise). `{}` is rejected with `400` `reason: missing_pkg` and changes nothing; to clear the list send `{"pkg": ""}` (`clear_managed()`). `--write-demo` sends `{}` once to show the `400`, then writes the current list back unchanged |
| Wi-Fi | `GET wifi` | Console endpoint. The hotspot password is never returned, only `ap.ap_pass_set`. In the container edition, Wi-Fi writes answer `409 managed_by_host`: the host manages the network |
| Renew, sign out | `POST auth/refresh`, `POST auth/logout` | After sign-out the old token gets `401` |

Errors are raised as `CelError` with `.status`, `.body`, `.error` and `.reason` (branch on `.reason` when there is one, not on the text). The tour stops on the first unexpected error and says what to do, for example on a device whose first-time setup is not finished:

```text
stopped: HTTP 403 setup_in_progress (first-time setup is not finished: complete the setup wizard in the console)
```

 `managed` and `wifi` are console endpoints: they are not in the customer contract (`openapi/openapi.json`), so their fields may change between releases; check `capabilities` and handle `404`. See [REST usage](../../docs/en/04-rest.md).

## 繁體中文

登入、讀 `whoami`、`device`、`status`、`capabilities`，列受管應用程式、讀 Wi-Fi，更新 token，登出，然後看到作廢的 token 拿到 401。Python 3.8 以上，只用標準庫：[`cel_rest.py`](cel_rest.py)。裡面的 `Cel` 類別（`login`、`refresh`、`refresh_if_needed`、`get`、`put`、`logout`、`capabilities`、`managed`、`set_managed`、`clear_managed`、`wifi`、`CelError`）可以直接複製到你的程式。

需要：裝置主控台在 `CEL_URL`（預設 `http://127.0.0.1:8080`：在 RUBIK Pi 主機上，或先開 SSH 通道，例如 `ssh -L 8080:127.0.0.1:8080 user@192.168.10.20`；主控台只聽 `127.0.0.1`），以及一個帳號。在主控台為程式建帳號（**系統 › 帳號與登入**，角色 `user`），把密碼放進只有你能讀的檔案，再照上面的指令執行。沒設 `CEL_PASS_FILE` 而且在終端機裡，程式會問密碼（不回顯）。程式不會印出密碼或 token。輸出的 `device:` 行裡 `version` 是映像的建置版本字串（`GET device` 的 `version` 原樣印出，不要解析它）。`API level 1` 是裝置的客戶 API 等級（`GET device` 的 `api_level`）：整數、只增不減，給應用程式用的端點或欄位增加時才往上加。要判斷裝置有沒有你的程式需要的端點，比 `api_level`，不要比 `version`。

| 部分 | 端點 | 說明 |
|---|---|---|
| 登入 | `POST auth/login` | `401`＝帳號或密碼錯：停下來，不要重試。`429`＝這個位址被鎖：主體有 `retry_after`（秒）；`login()` 在 60 秒以內會等一次，超過就放棄 |
| 狀態 | `GET whoami`、`device`、`status` | 只依賴契約列為一定會有的欄位，其他忽略 |
| 能力 | `GET capabilities`（免登入） | `features[]` 與 `unavailable[]`（`feature`、`reason` 固定碼如 `hardware_missing`／`not_in_edition`／`host_managed`、`detail`）。程式啟動時問一次 |
| 受管應用程式 | `GET managed`、`PUT managed` | 主控台端點，只有 Android（Linux 回 `404`）。寫入要 `admin` 或 `engineer` 帳號（`user` 回 `403`），清單裡每個套件都要已經安裝（否則回 `400 package not installed`）。送 `{}` 會被拒（`400`、`reason: missing_pkg`），什麼都不改；清空要明確送 `{"pkg": ""}`（`clear_managed()`）。`--write-demo` 會送一次 `{}` 示範 `400`，再把現有清單原樣寫回 |
| Wi-Fi | `GET wifi` | 主控台端點。熱點密碼一律不回，只有 `ap.ap_pass_set`。容器版的 Wi-Fi 寫入回 `409 managed_by_host`：網路由主機管理 |
| 更新、登出 | `POST auth/refresh`、`POST auth/logout` | 登出後舊 token 回 `401` |

錯誤以 `CelError`（`.status`、`.body`、`.error`、`.reason`）丟出；有 `.reason` 就依它判斷，不要比對文字。遇到沒預期的錯誤時程式會停下並說明怎麼處理，例如首次設定還沒完成的裝置會印 `stopped: HTTP 403 setup_in_progress (…)`。`managed`、`wifi` 是主控台端點，不在客戶契約（`openapi/openapi.json`）裡，欄位可能隨版本變動；先看 `capabilities`，並處理 `404`。見〈[REST 使用](../../docs/zh-TW/04-rest.md)〉。
