# REST API 參考

<!-- generated: tools/gen-reference.py -->

> 由 `tools/gen-reference.py` 從 `openapi/openapi.json` 產生。請勿手改，改原始檔後重跑工具。

本機 REST API，基底路徑 `/api/v1`。登入、token、角色見〈[REST 使用](../04-rest.md)〉。端點與標為*一定會有*的欄位只增不刪；回應可能比列出的多欄位。

| | | |
|---|---|---|
| `POST` | [`/auth/login`](#post-authlogin) | 帳密登入，換 Bearer token，有效 expires_in 秒（12 小時）。Android（原生與容器版）上 Android 重新啟動（裝置重開、容器重啟、容器裡的 Android 重開）時所有 token 也會結束：要重新登入 |
| `POST` | [`/auth/refresh`](#post-authrefresh) | 用還沒過期的 token 換新 token。舊 token 照樣有效到它自己的到期時間（要提早結束就拿它登出）。帳號已停用、刪除或改過密碼的 token 這裡也回 401 |
| `GET` | [`/whoami`](#get-whoami) | 目前 token 的使用者、角色與裝置序號（Android 容器＝安裝 ID；Android 另回 serial_source＝install_id｜hardware｜none） |
| `GET` | [`/status/summary`](#get-statussummary) | 粗粒度狀態（免登入；不含敏感資訊）。serial 給登入頁顯示（容器＝安裝 ID） |
| `GET` | [`/status`](#get-status) | 裝置狀態（運行時間、CPU、溫度） |
| `GET` | [`/device`](#get-device) | 裝置身分與版本（api_level＝客戶 API 等級，Android 讀 ro.cel.api.level，只增不減；serial：實機＝硬體序號；Android 容器＝安裝 ID，第一次開機產生、跟著 /data；Android 另回 serial_source＝install_id｜hardware｜none；fingerprint：Android＝system 的 ro.build.fingerprint（Kahlali 跑的 Android 版本），不是 vendor 的） |
| `GET` | [`/capabilities`](#get-capabilities) | 這台有哪些功能：platform（android｜linux）、分頁、要藏的卡片、支援的功能、unavailable[]（reason＝原因碼，見 components.schemas.Reason；android_too_old 另附 min_api；detail＝說明）。應用程式開機時問一次，不要自己猜版本。Android：tabs 列全部分頁、hide 空，unavailable 列這台／這版／這個 Android 版本做不到的功能 |
| `POST` | [`/auth/logout`](#post-authlogout) | 登出：伺服器端作廢這張 token（之後 Bearer／SSE cookie 都 401，服務重啟後仍作廢）並清 SSE cookie；回 204 |
| `GET` | [`/lock`](#get-lock) | 鎖定模式狀態（1.1 API3 起是客戶端點，任何已登入帳號；客戶只依賴 required）：mode＝locked｜unlocked、transitioning＝正在切換、lock_task_state＝畫面現在是不是真的鎖在受管應用程式（locked｜pinned｜none｜unknown）、managed＝受管套件名。主控台另用 source（set｜default｜edition）、目前 HOME、LockTask 白名單、開發者模式、解除時的監督方式、限制組（docs/LOCK-MODE.md），這些不在客戶契約裡 |
| `GET` | [`/managed`](#get-managed) | 列出受管應用程式清單、各自安裝／執行狀態與前景／背景角色（1.1 API3 起是客戶端點，任何已登入帳號；客戶只依賴 required：packages[]（每筆 pkg、installed，其他欄位依狀態）、foreground（套件名或 null）、background[]）。source、customer_vpn 是主控台用的 |

## POST /auth/login

帳密登入，換 Bearer token，有效 expires_in 秒（12 小時）。Android（原生與容器版）上 Android 重新啟動（裝置重開、容器重啟、容器裡的 Android 重開）時所有 token 也會結束：要重新登入

- **登入**: 不需要
- **平台**: android, linux

**請求主體（JSON）**

| 欄位 | 型別 | |
|---|---|---|
| `pass` | string | 必填 |
| `user` | string | 必填 |

**回應 200**

一定會有的欄位:

| 欄位 | 型別 |
|---|---|
| `expires_in` | integer |
| `role` | string |
| `token` | string |
| `user` | string |

**錯誤**

| 狀態碼 | 說明 |
|---|---|
| 401 | 帳密錯誤 |
| 429 | 登入嘗試過多（retry_after 秒） |

## POST /auth/refresh

用還沒過期的 token 換新 token。舊 token 照樣有效到它自己的到期時間（要提早結束就拿它登出）。帳號已停用、刪除或改過密碼的 token 這裡也回 401

- **登入**: Bearer token
- **角色**: `admin`, `engineer`, `hw`, `user`
- **平台**: android, linux

**回應 200**

一定會有的欄位:

| 欄位 | 型別 |
|---|---|
| `expires_in` | integer |
| `token` | string |

**錯誤**

| 狀態碼 | 說明 |
|---|---|
| 401 | 未登入，或 token 無效、過期或已作廢（登出，或帳號已停用、刪除、改過密碼） |
| 403 | 角色沒有權限 |

## GET /whoami

目前 token 的使用者、角色與裝置序號（Android 容器＝安裝 ID；Android 另回 serial_source＝install_id｜hardware｜none）

- **登入**: Bearer token
- **角色**: `admin`, `engineer`, `hw`, `user`
- **平台**: android, linux

**回應 200**

一定會有的欄位:

| 欄位 | 型別 |
|---|---|
| `role` | string |
| `serial` | string |
| `user` | string |

**錯誤**

| 狀態碼 | 說明 |
|---|---|
| 401 | 未登入，或 token 無效、過期或已作廢（登出，或帳號已停用、刪除、改過密碼） |
| 403 | 角色沒有權限 |

## GET /status/summary

粗粒度狀態（免登入；不含敏感資訊）。serial 給登入頁顯示（容器＝安裝 ID）

- **登入**: 不需要
- **平台**: android, linux

**回應 200**

一定會有的欄位:

| 欄位 | 型別 |
|---|---|
| `serial` | string |

## GET /status

裝置狀態（運行時間、CPU、溫度）

- **登入**: Bearer token
- **角色**: `admin`, `engineer`, `hw`, `user`
- **平台**: android, linux

**回應 200**

一定會有的欄位:

| 欄位 | 型別 |
|---|---|
| `cpu_pct` | number |
| `eth_config_warning` | string |
| `eth_config_warning_hint` | string |
| `headless` | boolean |
| `install_boot` | boolean |
| `temp_c` | number |
| `uptime_ms` | integer |

**錯誤**

| 狀態碼 | 說明 |
|---|---|
| 401 | 未登入，或 token 無效、過期或已作廢（登出，或帳號已停用、刪除、改過密碼） |
| 403 | 角色沒有權限 |

## GET /device

裝置身分與版本（api_level＝客戶 API 等級，Android 讀 ro.cel.api.level，只增不減；serial：實機＝硬體序號；Android 容器＝安裝 ID，第一次開機產生、跟著 /data；Android 另回 serial_source＝install_id｜hardware｜none；fingerprint：Android＝system 的 ro.build.fingerprint（Kahlali 跑的 Android 版本），不是 vendor 的）

- **登入**: Bearer token
- **角色**: `admin`, `engineer`, `hw`, `user`
- **平台**: android, linux

**回應 200**

一定會有的欄位:

| 欄位 | 型別 |
|---|---|
| `api_level` | integer |
| `fingerprint` | string |
| `flavor` | string |
| `headless` | boolean |
| `manufacturer` | string |
| `model` | string |
| `serial` | string |
| `version` | string |

**錯誤**

| 狀態碼 | 說明 |
|---|---|
| 401 | 未登入，或 token 無效、過期或已作廢（登出，或帳號已停用、刪除、改過密碼） |
| 403 | 角色沒有權限 |

## GET /capabilities

這台有哪些功能：platform（android｜linux）、分頁、要藏的卡片、支援的功能、unavailable[]（reason＝原因碼，見 components.schemas.Reason；android_too_old 另附 min_api；detail＝說明）。應用程式開機時問一次，不要自己猜版本。Android：tabs 列全部分頁、hide 空，unavailable 列這台／這版／這個 Android 版本做不到的功能

- **登入**: 不需要
- **平台**: android, linux

**回應 200**

一定會有的欄位:

| 欄位 | 型別 |
|---|---|
| `api` | string |
| `features` | array |
| `hide` | array |
| `platform` | string |
| `tabs` | array |
| `unavailable` | array |

## POST /auth/logout

登出：伺服器端作廢這張 token（之後 Bearer／SSE cookie 都 401，服務重啟後仍作廢）並清 SSE cookie；回 204

- **登入**: Bearer token
- **角色**: `admin`, `engineer`, `hw`, `user`
- **平台**: android, linux

**回應 204**

（沒有主體）

**錯誤**

| 狀態碼 | 說明 |
|---|---|
| 401 | 未登入，或 token 無效、過期或已作廢（登出，或帳號已停用、刪除、改過密碼） |
| 403 | 角色沒有權限 |
| 500 | logout not persisted：作廢沒寫進檔案（服務重啟前仍作廢） |

## GET /lock

鎖定模式狀態（1.1 API3 起是客戶端點，任何已登入帳號；客戶只依賴 required）：mode＝locked｜unlocked、transitioning＝正在切換、lock_task_state＝畫面現在是不是真的鎖在受管應用程式（locked｜pinned｜none｜unknown）、managed＝受管套件名。主控台另用 source（set｜default｜edition）、目前 HOME、LockTask 白名單、開發者模式、解除時的監督方式、限制組（docs/LOCK-MODE.md），這些不在客戶契約裡

- **登入**: Bearer token
- **角色**: `admin`, `engineer`, `hw`, `user`
- **平台**: android

**回應 200**

一定會有的欄位:

| 欄位 | 型別 |
|---|---|
| `devmode` | boolean |
| `home` | any |
| `launcher` | any |
| `lock_task_packages` | array |
| `lock_task_state` | string |
| `managed` | array |
| `mode` | string |
| `restrictions` | object |
| `source` | string |
| `transitioning` | boolean |
| `unlocked_supervise` | string |

**錯誤**

| 狀態碼 | 說明 |
|---|---|
| 401 | 未登入，或 token 無效、過期或已作廢（登出，或帳號已停用、刪除、改過密碼） |
| 403 | 角色沒有權限 |

## GET /managed

列出受管應用程式清單、各自安裝／執行狀態與前景／背景角色（1.1 API3 起是客戶端點，任何已登入帳號；客戶只依賴 required：packages[]（每筆 pkg、installed，其他欄位依狀態）、foreground（套件名或 null）、background[]）。source、customer_vpn 是主控台用的

- **登入**: Bearer token
- **角色**: `admin`, `engineer`, `hw`, `user`
- **平台**: android

**回應 200**

一定會有的欄位:

| 欄位 | 型別 |
|---|---|
| `background` | array |
| `customer_vpn` | string |
| `customer_vpn_state` | string |
| `foreground` | any |
| `foreground_invalid` | boolean |
| `packages` | array |
| `source` | string |

**錯誤**

| 狀態碼 | 說明 |
|---|---|
| 401 | 未登入，或 token 無效、過期或已作廢（登出，或帳號已停用、刪除、改過密碼） |
| 403 | 角色沒有權限 |

## 原因碼

`capabilities.unavailable[]` 與錯誤主體裡 `reason` 的值（`components.schemas.Reason`）。原因碼只增不刪、不改名。

| 原因碼 | 意思 |
|---|---|
| `android_too_old` | 這個 Android 版本沒有（min_api 是需要的最低 API level） |
| `kernel_missing` | kernel 缺這項功能需要的支援（例如 PSI、cgroup v2、BPF） |
| `hal_missing` | 裝置的 vendor HAL 不支援 |
| `hardware_missing` | 這台裝置沒有這項硬體（例如沒有數據機） |
| `container_limited` | Android 跑在容器裡時拿不到 |
| `host_managed` | Android 跑在容器裡，這項由主機管理；請改用主機的工具 |
| `not_in_edition` | 本版不提供 |
| `not_android` | 只有 Android 後端有 |
| `no_lali_browser` | 沒有安裝 LaliBrowser |
| `policy_disabled` | 部署政策關閉 |
| `not_configured` | 這台還沒設定 |
| `not_licensed` | 整合版功能，公開版未開 |
| `missing_dependency` | 缺需要的軟體套件（detail 寫是哪個） |
| `platform_fixed` | 這個 Android 版本自己決定這件事，沒有可改的設定 |
| `setting_write_rejected` | Android 拒絕寫入設定，或讀回的值跟寫入的不同 |
| `component_missing` | 這份系統映像沒有帶這項功能需要的元件（detail 說是哪個） |
| `not_in_version` | 已規劃，這個版本還沒有 |
