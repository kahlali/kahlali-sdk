# 4. REST 使用

[手冊目錄](../README.md#繁體中文) · [English](../en/04-rest.md)

平台提供本機的 REST API：你送 HTTP 請求，拿回 JSON。它在 8080 埠的 `/api/v1`，跟網頁主控台是同一個伺服器。凡是不走 AIDL stub 的程式都可以用它。可以是主機上的腳本、Linux 程式、網頁（見〈[第 5 章](05-web-ui.md)〉），或偏好用 HTTP 的 Android 應用程式。

契約是 [`openapi/openapi.json`](../../openapi/openapi.json)。它是 OpenAPI 3.0.3 格式的檔案，內容是 API 的客戶子集。每個端點的說明見〈[REST 參考](reference/rest.md)〉。裡面的端點，以及列為一定會有的回應欄位，只增不刪。回應可能多出其他欄位，程式要忽略不認得的欄位。

## 連到哪裡

| 從 | URL |
|---|---|
| Kahlali 容器裡的應用程式 | `http://127.0.0.1:8080` |
| 主機（[RUBIK Pi 3](https://www.rubikpi.ai/) 或 [Raspberry Pi 5](https://www.raspberrypi.com/products/raspberry-pi-5/)，或試用時的 PC、Mac），照 kahlali-container Quick start 設定（`-p 127.0.0.1:8080:8080`） | `http://127.0.0.1:8080` |
| 另一台電腦 | 先開到主機的 SSH 通道：`ssh -L 8080:127.0.0.1:8080 <主機>`。再用 `http://127.0.0.1:8080` |

主控台是明文 HTTP，沒有加密。請照 Quick start 綁在 `127.0.0.1`，遠端存取走 SSH 通道。不要把 8080 開在不信任的網路上。Android 應用程式呼叫 `http://127.0.0.1:8080` 時，要對這個位址允許明文 HTTP。做法是在[網路安全設定](https://developer.android.com/privacy-and-security/security-config)裡，對 `127.0.0.1` 加一段 `domain-config`。

能 `GET` 的路徑都能 `HEAD`。狀態碼和標頭（含 `Content-Length`）跟 `GET` 一樣，只是沒有主體。這適合做健康檢查，例如 `curl -I http://127.0.0.1:8080/api/v1/status/summary`。兩條事件串流（`events`、`metrics/stream`）對 `HEAD` 回 `405`。

## 登入

```http
POST /api/v1/auth/login
Content-Type: application/json

{"user": "myapp", "pass": "…"}
```

```json
{"token": "…", "expires_in": 43200, "user": "myapp", "role": "user"}
```

token 是一把有期限的鑰匙，代表你已經登入。之後每個呼叫都帶上 `Authorization: Bearer <token>`。不需要登入的呼叫只有這些：`POST auth/login`、`GET status/summary`、`GET capabilities`。另外兩個是主控台登入頁拿外觀用的：`GET branding/theme` 與 `GET branding/asset/{name}`。裝置自己螢幕上的主控台還會用 `auth/local`。它只在裝置內部有效，不是給你的程式用的。

登入回 `429`，表示這個位址失敗太多次。主體是 `{"error": "too many failed attempts", "retry_after": <秒>}`。等那麼久再試，太久就放棄。遇到 `401` 絕對不要迴圈重試。

密碼不要寫在程式碼、指令列或環境變數裡。請從檔案讀，或用你平台的祕密儲存。範例用的是 `CEL_PASS_FILE`，它的值是那個檔案的路徑。

## 更新 token

token 的有效期是 `expires_in` 秒（12 小時）。在 Android 上（原生與容器版），Android 重新啟動時 token 也會結束。裝置重開、容器重啟，或容器裡的 Android 重開，都算重新啟動。例如 Kahlali 為了自癒而重開 Android。之後所有 token 都回 `401 unauthorized`，也不能更新，要重新登入。token 到期前，換一張新的：

```http
POST /api/v1/auth/refresh
Authorization: Bearer <目前的 token>
```

```json
{"token": "<新 token>", "expires_in": 43200}
```

之後改用新 token。長時間執行的程式，可以在剩不到 10 分鐘時更新。見 [`examples/python-rest`](../../examples/python-rest/) 的 `refresh_if_needed()`。已過期的 token 不能更新，要重新登入。

舊 token 照樣有效，直到它自己的到期時間。所以已經帶著它送出的呼叫不會失敗。登入時設的串流 cookie（見[第 5 章](05-web-ui.md)）也繼續能用。要提早結束舊 token，就拿它登出。已作廢的 token 不能更新：refresh 回 `401`。token 作廢的情況是：有人拿它登出過，或帳號已停用、刪除、改過密碼（見[下面](#帳號與角色)）。

`POST auth/logout` 會在裝置端作廢這張 token，回 204。之後這張 token 一律回 401。

## 帳號與角色

管理者在主控台建立帳號（**系統 › 帳號與登入**）。每個帳號有一個角色：

| 角色 | 讀取 | 寫入 | 用途 |
|---|---|---|---|
| `admin` | 全部 | 全部：帳號、鎖定、應用程式、允許清單…… | 管理設備的人。不要給程式用 |
| `engineer` | 全部，但不含帳號、登入鎖定、adb 金鑰、通知紀錄與進階模式 | 維運與診斷，例如網路測試、受管應用程式清單。不含帳號、鎖定、安裝應用程式、受管應用程式的執行期權限與特殊權限（例如顯示在其他應用程式上層）、允許清單 | 維運工具、服務用 UI |
| `hw` | 大部分狀態 | 網路設定¹、硬體測試 | 硬體測試工具 |
| `user` | 大部分狀態（不含帳號、稽核紀錄、允許清單） | 只有網路設定¹ | **你的應用程式或腳本** |

¹ 容器版的網路由主機管理。所以這些寫入不論哪個角色、包括 `admin`，一律回 `409 managed_by_host`：`eth`、`wifi` 與其他 Wi-Fi、乙太網路設定。容器版沒有熱點（`wifi/ap…`）與行動網路（`mobile…`），會回 `501 not_in_edition`。私人 DNS（`private-dns`）不算在這些網路設定裡，它要 `admin` 或 `engineer`。主控台的網路頁只顯示給 `admin` 與 `engineer`。

〈[REST 參考](reference/rest.md)〉的每個操作都列了能呼叫的角色。請給每支程式一個自己的 `user` 帳號。這樣要撤銷時，才不會影響別人。

停用、刪除帳號，或替它設新密碼，會結束它已經有的 session。改角色不會。被結束的 token 之後一律回 `401 unauthorized`，`POST auth/refresh` 也一樣。已經用它們開著的事件串流，會在幾秒內關閉：

| 變更 | 這個帳號已經有的 token |
|---|---|
| 停用（`PUT users/{user} {"enabled": false}`） | 全部作廢。之後重新啟用也不會恢復，要重新登入 |
| 刪除（`DELETE users/{user}`） | 全部作廢，之後再建同名帳號也一樣 |
| 管理者設新密碼（主控台或 `PUT users/{user} {"pass": …}`） | 全部作廢 |
| 改自己帳號的密碼 | 送出這次變更的那張 token 繼續有效，所以主控台不會被登出。其他全部作廢 |
| 改角色 | 保留。每個呼叫都會重新查角色，所以新角色從下一個呼叫開始生效。降級也一樣 |

要收回某支程式的存取權，就停用它的帳號或替它設新密碼。登出（`POST auth/logout`）只作廢送出登出的那一張 token。

首次開機時，`admin` 必須先設新密碼，大部分呼叫才會通。在那之前，除了 `GET whoami`、`GET setup/state`、`POST auth/refresh`、`POST auth/logout` 和改自己的密碼，其餘都回 `403 password_change_required`。設定精靈包括密碼、授權與精靈自己的步驟。精靈完成之前，其他帳號一律回 `403 setup_in_progress`，`admin` 也只能用精靈要用的呼叫。需要先同意授權的呼叫，回 `403 license_not_accepted`。

## 常用操作

以下每一項都在 [`examples/python-rest`](../../examples/python-rest/) 裡。[`examples/curl`](../../examples/curl/) 也有對應的單行指令。

| 要做什麼 | 呼叫 | 要知道的事 |
|---|---|---|
| 這台能做什麼？ | `GET capabilities` | `platform`（`android`｜`linux`）、`features[]`，以及 `unavailable[]`（`feature`、`reason` 固定碼、`detail`）。開機時問一次，把做不到的藏起來。不要用 Android 版本自己猜 |
| 裝置狀態 | `GET status`、`GET device`、`GET whoami` | 只依賴契約列為一定會有的欄位。其他欄位依版本別與平台而定 |
| 受管應用程式：讀 | `GET managed` | 1.1 起是客戶契約，任何帳號都能讀。`packages[]`（每筆有 `pkg`、`installed`）、`foreground`（套件名，沒有時為 `null`）、`background[]`。只有 Android（Linux 回 `404`） |
| 鎖定模式：讀 | `GET lock` | 1.1 起是客戶契約，任何帳號都能讀。`mode`（`locked`｜`unlocked`）、`transitioning`、`lock_task_state`（畫面現在是不是真的鎖在受管應用程式：`locked`、`pinned`、`none`、`unknown`）、`managed[]`。只有 Android（Linux 回 `404`） |
| 受管應用程式：改 | `PUT managed {"pkg": "a.b.c,d.e.f"}` | 只有 `admin`、`engineer` 帳號（`user` 回 `403`）。每個套件都要已經安裝。否則回 `400 package not installed: …`，什麼都不改。送 `{}` 或空主體會被拒（`400`、`reason: missing_pkg`），什麼都不改。要清空，請明確送 `{"pkg": ""}`。整串 `pkg`（含逗號）最多 91 個字元，因為它存在系統屬性裡。一般長度的套件名，大約放得下 3 個。超過會被拒（`400`、`reason: too_long`），什麼都不改。要放更多個，請寫在部署設定裡 |
| 受管應用程式：指定前景 | `PUT managed {"foreground": "com.example.app"}` | 只有 `admin`、`engineer` 帳號。預設清單第一個是前景（[概念](01-concepts.md#受管應用程式)）。這個呼叫從清單裡另選一個（不在清單裡回 `400`）。`"none"`：沒有前景，全部在背景執行。`""`：回到清單第一個。可以單獨送，也可以跟 `pkg` 一起送。安裝範例程式，或 `PUT lock` 帶 `pkg`，也會寫入這個設定。之後前景就不再只是清單第一個。要回到第一個，請送 `""` |
| Wi-Fi：讀 | `GET wifi` | `sta`、`scan`、`ap`。熱點密碼一律不回。`ap.ap_pass_set` 表示有沒有設。Linux 沒有熱點，所以 `ap` 是 `{}` |
| 登出 | `POST auth/logout` | `204`。token 在裝置端作廢 |

`GET managed`、`GET lock` 從 1.1 起是客戶端點：上面列的欄位會一直在。回應裡還有主控台用的欄位，可能隨版本變動，請忽略。`PUT managed`、`wifi` 是主控台端點。行為如上，但它們不在客戶契約（`openapi/openapi.json`）裡，所以回應欄位可能隨版本變動。客戶端點涵蓋得到的，請優先用客戶端點；在 Android 上也可以用 AIDL。裝置上的應用程式要讀自己的狀態、申請成為受管，可以改用 [`ICelHealth`](03-aidl.md#自己的狀態與申請成為受管)。

### 其他主控台端點

主控台還用了同一組 API 的其他端點。下面這些在其他 Kahlali 文件裡提到過。它們同樣是主控台端點：不在客戶契約裡，只有 Android 有（Linux 回 `404`），回應也可能隨版本變動。範例裡沒有它們的程式。主體是 JSON 的，可以用 [`cel.sh`](../../examples/curl/) 以 `admin` 帳號送出。

| 要做什麼 | 呼叫 | 要知道的事 |
|---|---|---|
| 鎖定模式：切換 | `PUT lock {"mode": "locked", "confirm": true}` | 只有 `admin`。一定要帶 `confirm`（沒帶回 `400`）。可以帶 `pkg`：先把這支已安裝的應用程式設成前景受管應用程式。這會寫入[前景設定](#常用操作)。原本的前景應用程式會移出清單，背景受管應用程式保留。上一個切換還沒做完，或沒有受管應用程式可鎖（`no_managed_app`）時，回 `409`。解除用 `"mode": "unlocked"` |
| 限制組 | `GET lock/restrictions`、`PUT lock/restrictions {"set": {"adjust_volume": "locked"}, "confirm": true}` | 寫入只有 `admin`。值是 `off`、`locked`、`always`。`GET` 列出項目、各項政策，以及這台有沒有作用。`forced_by` 有值的項目一律套用，主控台顯示為固定。這時 `policy` 只是存著的設定值，可能寫 `off`。實際規則看 `effective_policy`（這類項目是 `always`），現在有沒有套用看 `active`。改這類項目回 `409`，什麼都不寫。`applicable: false` 的項目在這台沒有作用，例如沒有相機。把它設成 `locked` 或 `always`，回 `409 not_applicable`，附 `id` 與 `detail`，什麼都不寫。設 `off` 照收，送來的值等於已存值也照收。所以外接相機拔掉期間，重送同一份設定不會失敗 |
| 安裝 APK | `POST apps/install` | 只有 `admin`。主體就是 APK 本身，不是 JSON。要帶 `Content-Type: application/vnd.android.package-archive` 和 `Content-Length`。`?then=lock`：裝好後設成受管應用程式並鎖定。`?pkg=`：預期的套件名。與已安裝版的簽章不同時回 `409`。超過大小上限（預設 300 MB）回 `413` |
| 範例程式 | `GET apps/sample`、`POST apps/sample {"action": "install", "confirm": true}` | 寫入只有 `admin`。安裝後它就是前景受管應用程式。這會寫入[前景設定](#常用操作)。`"action": "remove"` 移除 |
| 停止／恢復受管應用程式 | `POST managed/stop`、`POST managed/resume` | 只有 `admin`。停止會一直有效到你恢復。可帶 `pkg` |
| API 允許清單 | `GET api-clients`、`PUT api-clients {"clients": "com.example.app"}` | 讀：`admin` 或 `engineer`。寫入只有 `admin`。`PUT` 會取代現場清單。送空字串就是清除，回到部署設定的清單。現場清單總長上限 4000 字元（超過回 `400`），大約放得下 40 筆綁 SHA-256 的項目。受管應用程式不必列就允許。如果清單已經有它的一筆，就以那一筆為準，例如部署設定綁了簽章。見〈[呼叫者身分](01-concepts.md#呼叫者身分與-api-允許清單)〉 |
| 殺程序紀錄 | `GET kills` | `admin` 或 `engineer`。系統結束的每一支應用程式與原因。主控台在 **維運工具 › 殺程序紀錄** |
| 申請成為受管 | `GET managed/requests`、`POST managed/requests {"id": "3fa91c02", "action": "approve", "confirm": true}` | 應用程式用 `ICelHealth.requestManaged()` 送來的申請。讀：`admin` 或 `engineer`。核准或拒絕（`"action": "deny"`）：只有 `admin`。已處理或已過期回 `404`。核准了但沒有生效回 `409`（`list_full`、`signature_changed`、`not_installed`）。主控台在**應用** |
| 監督設定 | `GET managed/supervisor`、`PUT managed/supervisor {"set": {"cooldown_after": 5}}` | 寫入只有 `admin`。所有值會先檢查。任一個超出範圍，就整批不寫（`400`）。預設值見[預設值](https://github.com/kahlali/kahlali-container/blob/main/docs/defaults.zh-TW.md) |

### 版本別與執行形式

| | 原生 Android | 容器版 | Linux |
|---|---|---|---|
| `capabilities`、`status`、`device`、`whoami`、登入 | 有 | 有 | 有 |
| `GET managed`、`PUT managed`，以及上面的[其他主控台端點](#其他主控台端點) | 有（`apps/sample`：整合版沒有範例程式） | 有 | `404` |
| `GET wifi` | 有 | 有 | 有 |
| Wi-Fi 等網路寫入 | 有 | `409 managed_by_host`。請到主機上改 | 有 |
| 熱點（`wifi/ap…`） | 整合版 | `501 not_in_edition` | `404` |
| 行動網路與簡訊（`mobile…`、`sms…`） | 整合版 | `501 not_in_edition`（讀取也是） | `mobile…`：設備有數據機才有；`sms…`：`404` |

## 錯誤

每個錯誤都有 JSON 主體，裡面有 `error` 字串：

```json
{"error": "unauthorized"}
```

| HTTP | `error` | 意思 | 怎麼處理 |
|---|---|---|---|
| 400 | （文字） | 請求主體或參數不合法 | 修正請求 |
| 401 | `unauthorized` | 沒帶 token、token 錯、過期、是 Android 上次重新啟動前發的，或已作廢（登出過，或帳號已停用、刪除、改過密碼） | 重新登入。不要迴圈 |
| 401 | `bad credentials` | 登入時帳號或密碼錯 | 停下來回報。一直重試會被鎖 |
| 403 | `forbidden (role=…)`、`admin only` | 這個帳號的角色不能做這件事。`admin only` 表示這個呼叫只有 `admin` 帳號能做 | 換有權限的帳號 |
| 403 | `password_change_required`、`setup_in_progress`、`license_not_accepted` | 首次設定還沒完成 | 到主控台完成設定 |
| 403 | `read_only_locked` | 鎖定中，裝置螢幕上的主控台是唯讀 | 先登入，也就是進入維護模式 |
| 404 | `no such endpoint` | 這個平台或版本沒有 | 查參考。當作不支援 |
| 405 | `GET only`、`POST only`…… | 方法錯。對 `/api/v1/` 以外的路徑寫入，也會回 `405 GET only`，所以先檢查路徑 | 修正方法或路徑 |
| 409 | `managed_by_host` | 容器版：這項（網路設定）由主機管理 | 在主機上改 |
| 409 | `not_applicable`（附 `id`、`detail`） | 限制組裡在這台沒有作用的項目（例如沒有相機），被改成 `locked` 或 `always`。什麼都不寫。送來的值等於已存值時照收 | 維持 `off`。每項有沒有作用，看 `GET lock/restrictions` 的 `applicable` |
| 429 | `too many failed attempts`（＋`retry_after` 秒） | 這個位址登入失敗太多次 | 等 `retry_after` 秒。修正密碼 |
| 501 | `not_in_edition` | 這個版本沒有這個功能 | 把功能藏起來 |
| 5xx | （文字） | 平台錯誤 | 稍後再試，每次等久一點。持續發生就回報 |

登入失敗依來源位址限制。連錯 5 次，這個位址鎖 30 秒。之後每多錯一次，時間加倍，最多 15 分鐘。成功一次就歸零。另外還有一道限制：裝置以外的位址在 5 分鐘內合計錯 30 次時，這些位址全部鎖 60 秒。密碼錯的程式必須停下來，不要重試。

更多見〈[錯誤碼與疑難排解](06-errors.md)〉。

## 範例

| 範例 | 語言 | 示範 |
|---|---|---|
| [`examples/python-rest`](../../examples/python-rest/) | Python 3.8+，只用標準庫 | 登入（含 `429` 處理）、狀態、能力、受管應用程式、Wi-Fi、更新 token、登出、錯誤處理 |
| [`examples/c-rest`](../../examples/c-rest/) | C11＋POSIX socket | 登入並讀三個端點，不需要 JSON 函式庫 |
| [`examples/curl`](../../examples/curl/) | POSIX shell＋curl | 在終端機試打任何端點。上面常用操作都有現成指令 |
| [`examples/web-dashboard`](../../examples/web-dashboard/) | HTML＋JavaScript | 瀏覽器裡的小 UI（見〈[第 5 章](05-web-ui.md)〉） |
| [`shell-api/`](../../shell-api/) | Python、C | 同樣的 client，附離線測試向量（`shell-api/tests/run.sh`） |

---

Android 是 Google LLC 的商標。Kahlali 以 Android 開放原始碼專案（AOSP）為基礎。
