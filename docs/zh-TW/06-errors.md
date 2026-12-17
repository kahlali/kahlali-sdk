# 6. 錯誤碼與疑難排解

[手冊目錄](../README.md#繁體中文) · [English](../en/06-errors.md)

這一章列出可能出錯的地方、代表什麼意思、該怎麼處理。在下面的表裡找你看到的錯誤就好。

## AIDL

| 發生什麼 | 意思 | 怎麼處理 |
|---|---|---|
| `bindService()` 回 `false` | 這台沒有 Kahlali 平台 | 查 `adb shell pm path com.coreedgelab.celshell`。在一般手機或 Android 模擬器上這是正常的。請走你的模擬路徑 |
| 一直沒有 `onServiceConnected` | 平台還在啟動，或拒絕綁定（`onNullBinding`）。新的資料 volume 第一次開機，可能要好幾分鐘 | 等 `adb shell getprop sys.boot_completed` 印出 `1`。看 `adb logcat -d \| grep CelShell` |
| 讀取方法丟 `SecurityException` | 應用程式不在 API 允許清單，或綁定的憑證不符 | 在 **應用 › 應用程式權限 › API 允許清單** 加入套件。`adb logcat -d` 的 `CelApiGuard` 行有實測的 SHA-256 |
| 寫入方法回 `STATUS_DENIED`（2） | 同上。寫入方法用狀態碼回報拒絕 | 同上 |
| `ICelNetwork`：`STATUS_UNSUPPORTED`（3），detail 以 `managed_by_host` 開頭 | 容器版：網路由主機管理。讀取照常可用 | 在主機上改。應用程式裡把這個控制項藏起來 |
| `ICelNetwork`：`STATUS_UNSUPPORTED`（3），其他 detail | 這台或這版映像沒有這個能力 | 提供功能前先看 `getCapabilities()` |
| `ICelLocation`：`STATUS_UNSUPPORTED`（3）（沒有 detail：定位方法只回 `int`） | `setLocationEnabled`：平台改不了定位總開關（`canControlMasterSwitch` 為 `false`） | 提供功能前先看 `ICelLocation.getCapabilities()` |
| `ICelLocation.requestFix()` 回 `STATUS_PENDING`（1），但一直沒有定位結果 | 沒有定位來源。容器版的 `getCapabilities()` 回 `hasGnss = false`、`hasNetworkProvider = false`。搜星立即結束，並推送 `onLocationStateChanged`，但沒有定到位 | 只在 `getCapabilities()` 回報 `hasGnss` 或 `hasNetworkProvider` 時顯示定位功能 |
| `ICelDevice`：`STATUS_DENIED`（2），`reason` 是 `not_managed` | 這個介面只給受管應用程式；在允許清單上還不夠 | 到主控台的**應用**把它設為受管 |
| `ICelDevice`：`signature_mismatch` | 簽章憑證跟裝置上記的不同 | 確認是你的應用程式後，把 `套件:SHA-256` 寫進 API 允許清單。`adb logcat -d` 的 `CelDeviceService` 行有實測值 |
| `ICelDevice`：`not_in_allowlist`、`not_pinned` | 改時間要在 API 允許清單裡，而且附憑證指紋 | 加入 `套件:SHA-256` |
| `ICelDevice.reboot()`：`reboot_too_soon`、`recently_booted`、`update_in_progress` | 重新開機的限制 | 等 `retryAfterMs`（大於 0 時），或更新完再試 |
| `ICelHealth.requestManaged()`：`STATUS_PENDING`（1）、`pending_approval` | 不是錯誤：由管理員在主控台決定 | 之後看 `getSelfStatus().request`（`approved`、`denied`、`expired`、`failed`） |
| `ICelHealth.requestManaged()`：`recently_denied`、`rate_limited`、`queue_full` | 一天內被管理員拒絕過；10 秒只能申請一次；已經有 10 筆在等 | 等 `retryAfterMs`（大於 0 時），或請管理員處理 |
| `ICelHealth.requestManaged()`：`requests_off`、`shared_uid`、`system_caller` | 部署設定關掉了申請；應用程式跟別的應用程式共用 UID；系統程式不能申請 | 請管理員在主控台加入 |
| `ICelHealth`：`request` 是 `failed`，`requestReason` 是 `signature_changed`、`not_installed` 或 `list_full` | 核准了但沒有生效：申請後換了憑證、應用程式被移除，或受管清單滿了 | 用現在的版本重新申請；`list_full` 請找管理員 |
| `ICelDevice`：`STATUS_UNSUPPORTED`（3） | 這台裝置做不到；`reason` 說明原因 | 提供功能前先看 `ICelDevice.getCapabilities()` |
| `STATUS_PENDING`（1） | 已接受。平台還在套用 | 等回呼。不要迴圈重試 |
| `STATUS_INVALID`（4） | 參數不合法，例如 SSID 空白、偏好名稱不認得…… | 修正輸入。合法值在 `getCapabilities()` 裡 |
| `STATUS_ERROR`（5） | 其他 | 顯示 `detail`。附上 logcat（Android 的 log）回報 |
| 執行時 `NoClassDefFoundError: …$Stub` | stub 用 `compileOnly` 加入 | 改用 `implementation` |
| 回呼一直沒被呼叫 | 平台重啟後沒有重新註冊 | 每次 `onServiceConnected` 都重新註冊 |
| 新版本才有的方法丟例外或不存在 | 裝置實作的介面版本較舊 | 呼叫前用 `getInterfaceVersion()` 比對參考裡的「vN 起」 |
| `DeadObjectException` | 呼叫途中平台重啟 | 等 `onServiceConnected` 後再呼叫 |
| `RecoveryStatus.healthy == false` | 平台正在恢復連線 | 暫停自己的重試。顯示狀態 |
| `RecoveryStatus.stuck == true` | 自癒已放棄 | 顯示「需要現場處理」 |

## REST

| HTTP | `error` | 意思 | 怎麼處理 |
|---|---|---|---|
| 400 | （文字） | 主體或參數不合法 | 修正請求 |
| 401 | `unauthorized` | 沒帶 token、token 錯、過期、是 Android 上次重新啟動前發的，或已作廢（登出過，或帳號已停用、刪除、改過密碼） | 重新登入 |
| 401 | `bad credentials` | 帳號或密碼錯 | 停下來。一直重試會變成 429 |
| 403 | `forbidden (role=…)`、`admin only` | 帳號角色不能呼叫這個。`admin only` 表示這個呼叫只有 `admin` 帳號能做 | 換對的角色（〈[角色](04-rest.md#帳號與角色)〉） |
| 403 | `password_change_required` | 這個帳號要先設新密碼。第一次登入，或密碼重設後，會這樣 | 到主控台登入並設定 |
| 403 | `setup_in_progress`、`license_not_accepted` | 首次設定還沒完成 | 到主控台完成設定精靈 |
| 403 | `read_only_locked` | 鎖定中，裝置上的主控台 session 是唯讀 | 先用帳號進入維護模式 |
| 404 | `no such endpoint` | 這個平台、版本沒有 | 當作不支援 |
| 405 | `GET only`、`POST only`…… | HTTP 方法錯，或對 `/api/v1/` 以外的路徑寫入 | 修正方法或路徑 |
| 409 | `managed_by_host` | 容器版：由主機管理 | 在主機上改 |
| 409 | `not_applicable`（附 `id`、`detail`） | `PUT lock/restrictions`：這一項在這台沒有作用（例如沒有相機），而且值跟已存的不同 | 維持 `off` |
| 429 | `too many failed attempts`、`retry_after` | 這個位址的登入被鎖 | 等 `retry_after` 秒 |
| 501 | `not_in_edition`（附 `edition`、`feature`、`reason`） | 這個版本沒有 | 把功能藏起來 |
| 500、503 | （文字） | 平台錯誤 | 稍後再試，每次等久一點。回報 |
| 連線被拒／逾時 | 容器沒在跑、8080 沒發布，或 SSH 通道沒開 | 跑 `docker ps`。確認 `-p 127.0.0.1:8080:8080`。確認通道 |

### 原因碼與 `GET capabilities`

有些事在這台裝置、這個版本或這個 Android 版本上做不到。這時回應是 `{ok:false, error, reason, detail, min_api?}`：

- `reason` 是固定的碼。[REST 參考](reference/rest.md#原因碼)列出全部。
- `detail` 是給人看的說明。
- `reason` 是 `android_too_old` 時，`min_api` 是需要的 Android API level。

原因碼只增不改不刪。程式請依 `reason` 判斷，不要比對 `detail` 文字。不是每個錯誤都帶 `reason`。容器版網路寫入的 `409` 只有 `{"error": "managed_by_host"}`。（同一件事在 `capabilities` 的原因碼是 `host_managed`。）所以也要看 `error`。

`GET capabilities` 一次回答所有功能，而且不用登入。`features` 列出做得到的。`unavailable[]` 列出其餘的，附 `feature`、`reason`、`detail`。應用程式開機時問一次，決定要提供哪些功能。不要自己從 Android 版本猜。

| `reason` | 單一呼叫回的 HTTP | 意思 |
|---|---|---|
| `android_too_old` | 501 | 這個 Android 版本沒有（`min_api` 是需要的 API level） |
| `kernel_missing`、`hal_missing`、`hardware_missing` | 501 | 這台的 kernel、vendor HAL 或硬體不支援 |
| `container_limited` | 501 | Android 跑在容器裡時拿不到 |
| `host_managed` | 409 | Android 跑在容器裡，這項由主機管理 |
| `not_in_edition` | 501 | 本版不提供 |
| `policy_disabled`、`not_configured` | 409 | 部署政策關閉，或還沒設定 |
| `not_licensed` | 403 | 這個版本的授權沒有開這項功能 |

## 回報問題時要收集的資訊

```sh
adb shell getprop ro.build.fingerprint
adb shell dumpsys package com.coreedgelab.celshell | grep versionName
adb logcat -d | grep -E 'CelShell|CelApiGuard|CelExample' > kahlali-log.txt
curl -s http://127.0.0.1:8080/api/v1/status/summary
```

分享 log 之前，先刪掉你認為不該公開的內容。不要附上密碼或 token。

## 常見問題

**應用程式在 Android 模擬器上正常，在 Kahlali 裝置上卻顯示「模擬」。** 應用程式找不到平台套件，或綁不上。請查三件事：

- `adb shell pm path com.coreedgelab.celshell` 有沒有印出路徑。
- `adb shell getprop sys.boot_completed` 是不是 `1`。不是的話，平台可能還在啟動。
- intent 的 action 與套件，是否跟〈[AIDL 使用](03-aidl.md#綁定)〉完全一樣。

在 Kahlali 上，少了 `<queries>` 不是原因。平台套件對所有應用程式都看得到。

**容器裡改網路設定沒有作用。** 這是預期的。容器的網路來自主機，容器改不了。網路讀取是真的。

**`validated` 是 true，但連不到我的伺服器。** `validated` 只表示系統自己的檢查通過了。在沒設這項檢查的網路上，它一律是 true。要知道連不連得到，就直接連你的伺服器。

**我的應用程式被停掉，而且沒有回來。** 有三種可能：

- 有人刻意停止它（`managed/stop`）。主控台會標成「已刻意停止」，並有「恢復」鈕。
- 設備在維護模式（`GET status` 的 `"maint": true`）。
- 設備在解除模式，有人關掉或強制停止它，或系統為了騰出記憶體結束了它。

這三種情況，平台都刻意不把應用程式拉回。解除時的這幾種情況也要回來的話，請鎖定設備。刻意停止在恢復之前一律有效。

**幾個小時後開始 401。** token 在 12 小時後過期了。請在到期前用 `POST auth/refresh` 更新。

**裝置或容器重啟後，每支程式都 401。** 在 Android 上（原生與容器版），這是預期的。token 只有效到 Android 重新啟動為止。容器重啟算重新啟動，Kahlali 為了自癒重開 Android 也算。請重新登入。長時間執行的程式，碰到任何呼叫回 `401`，就重新登入一次。那次登入也失敗，就停下來。

**token 還沒過期就 401。** 它被作廢了。可能是有人拿它登出，或管理者停用、刪除了帳號，或替它設了新密碼（[帳號與角色](04-rest.md#帳號與角色)）。請用目前的密碼重新登入。登入回 `401 bad credentials` 的話，就停下來問管理者，不要重試。

## 網路

| 發生什麼 | 意思 | 怎麼處理 |
|---|---|---|
| Android 17 上連區網設備逾時（UDP 回 `EPERM`），但 `127.0.0.1`、外網都正常 | 應用程式的 target SDK 是 37，沒有 `ACCESS_LOCAL_NETWORK` | 宣告 `<uses-permission android:name="android.permission.ACCESS_LOCAL_NETWORK"/>`。受管應用程式會自動取得。其他應用程式要 `perm_localnet_allow`（[概念 › 執行期權限](01-concepts.md#執行期權限)） |

---

Android 是 Google LLC 的商標。Kahlali 以 Android 開放原始碼專案（AOSP）為基礎。
