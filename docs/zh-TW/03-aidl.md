# 3. AIDL 使用

[手冊目錄](../README.md#繁體中文) · [English](../en/03-aidl.md)

AIDL 是 Android 上應用程式呼叫另一個應用程式裡服務的標準方式。呼叫透過 binder 傳遞，binder 是 Android 在應用程式之間傳遞呼叫的機制。應用程式要先綁定（bind）服務，也就是先跟它建立連線。平台提供四個這樣的服務，給裝置上的 Android 應用程式用：

| 介面 | Intent action | 用途 |
|---|---|---|
| `ICelNetwork` | `com.coreedgelab.cel.net.ICelNetwork` | 網路狀態、連線自癒狀態、Wi-Fi 掃描與連線、網路設定 |
| `ICelLocation` | `com.coreedgelab.cel.location.ICelLocation` | 定位能力、總開關、主動取一次 fix。它不給座標，座標請用 `LocationManager` |
| `ICelDevice`（1.1 起） | `com.coreedgelab.cel.device.ICelDevice` | 重新開機、裝置識別碼、時鐘與時區、自己的受管／鎖定狀態。只給受管應用程式 |
| `ICelHealth`（1.1 起） | `com.coreedgelab.cel.health.ICelHealth` | 應用程式自己的狀態、申請成為受管應用程式。任何應用程式都能用 |

都在套件 `com.coreedgelab.celshell` 裡。每個方法、欄位、值的說明，見〈[AIDL 參考](reference/aidl.md)〉。

## 把 stub 加進應用程式

應用程式需要從 AIDL 檔產生出來的 Java 類別，也就是 stub：`ICelNetwork`、`ICelNetwork.Stub`，以及各個 parcelable（透過 binder 傳遞的資料型別）。有兩種取得方式，結果相同：

- **用發布的 jar。** 從 [release](https://github.com/kahlali/kahlali-sdk/releases) 下載 `cel-api-stubs.jar`，放進 `app/libs/`，再加上 `implementation files('libs/cel-api-stubs.jar')`。
- **從本 repo 的凍結 AIDL 產生。** 把 `gradle/cel-api.gradle` 與 `api/aidl_api/` 複製進專案，相對位置保持一樣。在模組 `build.gradle` 最後加上 `apply from: '../gradle/cel-api.gradle'`。build 時會執行 Android SDK Build-Tools 的 `aidl`。[範例](../../examples/)就是這樣做。

要用 `implementation`，**不是** `compileOnly`。stub 與 proxy 類別必須在你的 APK 裡。用 `compileOnly` 的話，執行時會出現 `NoClassDefFoundError`，例如找不到 `ICelNetworkCallback$Stub`。

## Manifest：套件可見性

Android 11 以後，應用程式沒有宣告的其他套件，對它來說是隱藏的。請宣告平台套件：

```xml
<manifest …>
    <queries>
        <package android:name="com.coreedgelab.celshell" />
    </queries>
</manifest>
```

不需要任何 `<uses-permission>`。只有一個例外：`ICelDevice.getImei()` 要你的應用程式自己有 `READ_PHONE_STATE`。

在 Kahlali 上，平台套件以系統使用者 ID 執行。Android 不會隱藏這類套件，所以少了這段一樣綁得上。這是我們在 Android 16 上實測的。不過還是請留著。這是宣告依賴的標準做法，也沒有成本。

## 綁定

```kotlin
val intent = Intent("com.coreedgelab.cel.net.ICelNetwork").setPackage("com.coreedgelab.celshell")
val bound = context.bindService(intent, connection, Context.BIND_AUTO_CREATE)
// bound == false：這裡沒有 Kahlali 平台

val connection = object : ServiceConnection {
    override fun onServiceConnected(name: ComponentName, binder: IBinder) {
        net = ICelNetwork.Stub.asInterface(binder)          // 之後在背景執行緒呼叫
    }
    override fun onServiceDisconnected(name: ComponentName) {
        net = null    // 平台重啟；Android 會重新綁定並再呼叫 onServiceConnected
    }
}
```

- binder 呼叫要放在背景執行緒。它很快，但仍是跨程序的呼叫（IPC）。
- 平台也可能重啟，因為它也受監督。`onServiceDisconnected` 之後，會有新的 `onServiceConnected`。回呼要在那裡重新註冊。
- 在 `onDestroy`，或元件結束的地方，解除綁定。

## 授權

平台看的是**呼叫端應用程式**：它的 UID（Android 分給每個應用程式的使用者 ID）→ 套件 → 簽章憑證。應用程式裡沒有密碼或 token。

| 呼叫端 | 結果 |
|---|---|
| 受管應用程式 | 一律允許。但如果允許清單已經有它的一筆，就以那一筆為準。例如部署設定可能綁了它的簽章 |
| 在 API 允許清單上的應用程式（主控台 **應用 › 應用程式權限 › API 允許清單**，或 `PUT /api/v1/api-clients`） | 允許。如果那一筆是 `套件:SHA-256`，簽章憑證必須相符 |
| 其他應用程式 | 讀取方法丟 `SecurityException`。寫入方法回 `STATUS_DENIED` |

`ICelDevice` 比較嚴：只有**受管應用程式**能用，在允許清單上還不夠，而且拒絕一律是狀態碼、不丟例外。見[裝置管理](#裝置管理)。

`ICelHealth` 開放給**任何應用程式**，不用加進允許清單。它只回答呼叫端自己的事。見[自己的狀態與申請成為受管](#自己的狀態與申請成為受管)。

`getInterfaceVersion()` 與 `getInterfaceHash()` 不需要授權。所以你一定查得到裝置支援什麼。

「不行」有兩種，UI 上要分開處理：

```kotlin
try {
    val status = net.status                      // 讀取呼叫
    show(status)
} catch (e: SecurityException) {
    showNotAuthorized()                          // 有 Kahlali，但這支 app 沒被允許：要有人改允許清單
}
val r = net.startWifiScan()                      // 寫入呼叫：拒絕是狀態碼，不是例外
if (r.status == ICelNetwork.STATUS_DENIED) showNotAuthorized()
```

沒有綁定憑證時，平台會把實測到的簽章憑證寫進 log。把它複製進允許清單，就完成綁定：

```sh
adb logcat -d | grep CelApiGuard
# … put com.example.cel.network:C71577884D93… in the API allowlist …
```

## 版本與優雅降級

介面只增不刪：只會加東西，不會刪除或修改。每個凍結版本保存在 `api/aidl_api/<模組>/<N>/`。產生的 stub 帶著 `VERSION`，也就是你編譯時用的版本。裝置用 `getInterfaceVersion()` 回答它實作的版本。

```kotlin
val deviceVersion = net.interfaceVersion          // 不需要授權
if (deviceVersion >= 2) {
    // 第 2 版加入的方法（目前還沒有，這是寫法）
} else {
    // 退回替代做法，或把功能藏起來
}
```

照下面的規則，同一個 APK 在每台裝置上都能用：

- 某個方法是第幾版加入的，`getInterfaceVersion()` 要大於等於那一版，才呼叫它。[參考](reference/aidl.md)每一項都標了 *vN 起*。
- 裝置比你的 stub **新**沒有問題，因為舊方法永遠不變。
- UI 要顯示什麼，由 `getCapabilities()` 決定，不要看機型。例如 `hasCellular`、`hasGnss`、`hasNetworkProvider`。定位功能只在 `ICelLocation.getCapabilities()` 回報有來源時才顯示，也就是 `hasGnss` 或 `hasNetworkProvider`。
- 有些能力介面裡有，但這台或這個版本沒有。各介面回報的方式不同：
  - **`ICelNetwork`**：寫入呼叫回 `ApplyResult`，內含 `status` 與 `detail`。沒有的能力回 `STATUS_UNSUPPORTED`，並附 `detail`。容器版的網路由主機管理，所以每個網路寫入都回 `STATUS_UNSUPPORTED`，detail 以 `managed_by_host` 開頭。讀取照常可用。
  - **`ICelLocation`**：`setLocationEnabled` 與 `requestFix` 只回 `int` 狀態，沒有 detail。平台改不了定位總開關時（`canControlMasterSwitch` 為 `false`），`setLocationEnabled` 回 `STATUS_UNSUPPORTED`。容器版的 `getCapabilities()` 回 `hasGnss = false`、`hasNetworkProvider = false`。`requestFix()` 仍然回 `STATUS_PENDING`。沒有 GPS，所以搜星立即結束，並馬上推送 `onLocationStateChanged`，但沒有定到位。
  - **`ICelDevice`**：每個方法都回 `status` 與 `reason`（固定的原因碼），不丟例外。

## 寫入呼叫的契約

每個寫入方法都會回一個狀態，例如 `setEthernet`、`setMobile`、`connectWifi`、`startWifiScan`、`ICelLocation.setLocationEnabled`……。`ICelNetwork` 的方法把它放在 `ApplyResult` 裡，附上 `detail`。`ICelLocation` 的方法只回 `int`，沒有 detail：

| 狀態 | 意思 | 應用程式該做什麼 |
|---|---|---|
| `STATUS_APPLIED`（0） | 已寫入且讀回相符 | 完成 |
| `STATUS_PENDING`（1） | 已接受，但還沒完成。平台會持續重試 | 等回呼（`onConfigSettled`、`onWifiScanResults`、`onWifiStateChanged`、`onLocationStateChanged`）。**不要自己寫重試迴圈。** 它會跟平台的重試互相干擾 |
| `STATUS_DENIED`（2） | 不在允許清單 | 顯示「未授權」 |
| `STATUS_UNSUPPORTED`（3） | 這台或這個版本沒有 | 把功能藏起來 |
| `STATUS_INVALID`（4） | 參數不合法 | 修正輸入 |
| `STATUS_ERROR`（5） | 其他錯誤。見 `detail`（只有 `ICelNetwork` 有） | 回報 |

寫入是**冪等**的，也就是重送不會有副作用。送出跟現況相同的值，不會有任何動作，會回 `APPLIED`。所以每次啟動都套用一次設定也沒問題。

### `setEthernet`：上網用的固定 IP 要有能用的閘道

`role = "uplink"` 而且 `address` 是固定 IP 時，`gateway` 必填，而且必須是 `address` 網段裡的另一個位址（例如 `192.168.10.50/24` 配 `192.168.10.1`）。不符合的話，乙太網路會沒有預設路由，裝置經這條網路線就上不了網，所以呼叫會在寫入任何東西之前被拒絕：

| `detail` 開頭 | 原因 | 怎麼改 |
|---|---|---|
| `gateway: gateway_required` | `gateway` 是空的 | 把路由器位址傳進 `gateway`，或改用 `address = "dhcp"` |
| `gateway: gateway_not_in_subnet` | `gateway` 不在 `address` 的網段，或等於 `address` | 傳同網段路由器的位址、檢查 `address` 與前綴，或改用 `address = "dhcp"` |

兩種都回 `STATUS_INVALID`。不要閘道的固定 IP 請用 `role = "local"`（這種介面不提供對外連線）。`EthernetConfig.gateway` 的註解（「空＝不產生 default route」）說的是 `local`；`uplink` 照上面的規則。

## 回呼

```kotlin
private val callback = object : ICelNetworkCallback.Stub() {
    override fun getInterfaceVersion() = ICelNetworkCallback.VERSION   // 每個回呼 Stub 都必須寫
    override fun getInterfaceHash(): String = ICelNetworkCallback.HASH // 每個回呼 Stub 都必須寫
    override fun onRecoveryStateChanged(status: RecoveryStatus) { /* !healthy 時暫停自己的重試 */ }
    override fun onStatus(status: NetStatus) {}
    // … ICelNetworkCallback 的其他方法
}
net.registerCallback(callback)        // 平台馬上送一次 onStatus
```

- 回呼是單向的，會在 binder 執行緒上抵達。動 view 之前，先切回主執行緒。
- 列舉型的值，例如 `LinkType`、`RecoveryRung`……，在 Java／Kotlin 裡是一般的 `int` 常數。用 `LinkType.ETHERNET`、`RecoveryRung.STUCK` 等來比較。
- `onDefaultLinkChanged` 只是通知。既有的 socket 不會搬到新網路。

## 在應用程式裡使用連線自癒

應用程式連不到自己的伺服器時，先問平台，再決定要不要加強重試：

```kotlin
val r = net.recoveryStatus
when {
    r.stuck -> showNeedsService()                 // 階梯用盡：需要人到現場
    !r.healthy -> pauseRetriesFor(r)              // 平台正在復原；預期會中斷數十秒
    else -> { /* 網路正常：問題在 app 與伺服器之間 */ }
}
```

## 定位

`ICelLocation` 補上標準 API 沒有的兩件事。第一，它告訴你這版**為什麼**沒有網路定位，例如因為不含 Google 服務。第二，它可以代你的應用程式切換定位總開關。Android 只把這件事開放給平台或 Device Owner，Device Owner 是 Android 裡能管理整台設備的角色。provider 是否存在、是否開啟，`LocationManager` 也查得到（`hasProvider()`、`isProviderEnabled()`）。

正式版沒有網路定位，也就是沒有靠 Wi-Fi 或基地台的定位。GNSS 是衛星定位，例如 GPS。收不到 GNSS 的地方，例如室內，就沒有位置。平台開機時也會自動取一次 fix。

它不回傳座標。座標請用 `LocationManager` 讀，這樣 Android 會檢查你的應用程式自己的定位權限。見 [`examples/kotlin-location`](../../examples/kotlin-location/)。

## 裝置管理

`ICelDevice`（1.1 起）讓受管應用程式做幾件標準 Android 只給 Device Owner 做的事。Device Owner 是 Android 裡能管理整台設備的角色。這些功能 Android 本來就有，Kahlali 已經接好，所以你的應用程式不必自己當 Device Owner。

| 方法 | 做什麼 | 另外需要 |
|---|---|---|
| `getSelfState()` | 自己有沒有受管、角色是前景還是背景、裝置有沒有鎖定 | — |
| `getCapabilities()` | 這台裝置能用哪些功能 | — |
| `reboot()` | 重新開機 | — |
| `getSerial()`、`getWifiMac()` | 序號、Wi-Fi 出廠 MAC | — |
| `getImei(slot)` | IMEI，卡槽從 0 起算 | 你的應用程式有 `READ_PHONE_STATE` |
| `setTime(epochMs)`、`setTimeZone(id)`、`setAutoTime(on)` | 時鐘、時區、自動校時開關 | 在 API 允許清單裡，而且那一筆寫成 `套件:SHA-256` |

**誰能用。** 只有受管應用程式。平台還會比對簽章憑證，所以套件名相同的別的程式不能用。比對的依據依序是：允許清單裡的指紋、從主控台安裝時記下的憑證、第一次使用這個介面時記下的憑證。你換了簽章金鑰的話會收到 `signature_mismatch`，把 `套件:新的 SHA-256` 寫進 API 允許清單就能恢復。

```kotlin
val r = device.reboot()
when (r.status) {
    ICelDevice.STATUS_PENDING -> saveAndShowRestarting()       // 幾秒內重開
    ICelDevice.STATUS_DENIED -> when (r.reason) {              // 依 reason 判斷，不要比對 detail
        ICelDevice.REASON_REBOOT_TOO_SOON,
        ICelDevice.REASON_RECENTLY_BOOTED -> retryAfter(r.retryAfterMs)
        ICelDevice.REASON_UPDATE_IN_PROGRESS -> tryLater()
        else -> showNotAllowed(r.reason)
    }
    ICelDevice.STATUS_UNSUPPORTED -> hideRestartButton()
    else -> report(r.reason, r.detail)
}
```

**重新開機的限制。** 這些限制避免應用程式的錯誤讓裝置一直重開：

- 整台裝置每小時最多接受一次，所有應用程式合計。重開之後，要從這次開機起算滿一小時，才會再接受一次。改時鐘沒有用。
- 開機後 10 分鐘內、系統更新中、通話中都會拒絕。
- 每一次要求都會留在主控台的操作紀錄，被拒絕的也會。

**時間。** 自動校時開著時，`setTime` 回 `auto_time_on`，請先呼叫 `setAutoTime(false)`。可以設定的範圍是系統的建置日期到 2037-12-31。API 允許清單預設是空的，所以一開始沒有應用程式能改時間。已經用 `套件:SHA-256` 寫進清單的受管應用程式，也就能改時間。

**有些裝置做不到。** 這時回 `STATUS_UNSUPPORTED` 與原因，不會假裝成功：

| 情況 | 影響 | `reason` |
|---|---|---|
| 容器版 | 不能改時鐘與自動校時、讀不到 Wi-Fi MAC。這些由主機管理 | `managed_by_host` |
| 容器版，或沒有行動網路硬體 | 沒有 IMEI | `no_modem` |
| Kahlali 不是這台裝置的 Device Owner（一般映像不會這樣） | 重新開機、Wi-Fi MAC、時間類都不能用 | `not_device_owner` |

容器版的 `reboot()` 重開的是 Android 容器，不是主機。容器要用 `--restart unless-stopped` 這類重啟政策啟動，否則會停著。容器版的 `getSerial()` 回這份安裝的識別碼（`source` 是 `install_id`）。

IMEI、序號與 MAC 在很多地方算個人資料。平台不會把它們寫進 log，你的應用程式也請不要寫。完整範例見 [`examples/kotlin-device`](../../examples/kotlin-device/)。

## 自己的狀態與申請成為受管

`ICelHealth`（1.1 起）給裝置上任何應用程式用，不管是不是受管。它沒有套件名參數：平台從 binder 取得呼叫端，所以應用程式只能讀自己的事、只能替自己申請。不需要密碼或 token。

| 方法 | 做什麼 |
|---|---|
| `getCapabilities()` | 這支應用程式能不能讀自己的狀態、能不能申請，不能的話原因是什麼（`requestLimitedBy`）。`wouldAutoApprove` 為 true 表示申請會直接核准。被拒絕後要等的那一天不算在這裡，看 `getSelfStatus().request` |
| `getSelfStatus()` | 是不是受管；受管的話還有角色、裝置是否鎖定、平台怎麼重新啟動它（`supervised`、`stopped`、`coolingDown`、`gaveUp`、`relaunchCount`），以及最近一次申請的狀態。不是受管的應用程式，裝置與重新啟動相關欄位都是 `false`／`0` |
| `requestManaged(req)` | 申請成為受管應用程式。`req.role` 是 `ROLE_BACKGROUND`（預設）或 `ROLE_FOREGROUND`（畫面上那一支）；`req.note` 是給管理員看的短說明，最多 100 字 |

**申請會怎麼處理。**

| 情況 | 結果 |
|---|---|
| 這支應用程式在 API 允許清單上、寫成 `套件:SHA-256`，而且憑證相符 | `STATUS_APPLIED auto_approved`：立刻成為受管 |
| 其他應用程式 | `STATUS_PENDING pending_approval`：由管理員在主控台（**應用**）核准或拒絕。之後用 `getSelfStatus()` 看結果（`request` 會是 `approved`、`denied`、`expired` 或 `failed`） |
| 已經是受管 | `STATUS_APPLIED already_managed` |
| 已經有一筆在等 | `STATUS_PENDING`，`requestId` 相同（再呼叫不會多一筆） |

核准跟管理員把它加進受管清單一樣。`ROLE_FOREGROUND` 會換掉現在畫面上的應用程式。核准不會鎖定或解除鎖定裝置，那只有管理員能做。允許清單上只寫套件名（沒附憑證）的，不會自動核准。

**限制。** 等了一天沒人處理就過期。管理員拒絕後，同一支應用程式一天內不能再申請（`recently_denied`）。每支應用程式 10 秒只能申請一次（`rate_limited`）；一台裝置最多 10 筆在等（`queue_full`）。部署設定可以關掉申請（`requests_off`）。共用 UID 的應用程式與系統程式不能申請（`shared_uid`、`system_caller`）。申請之後換了簽章、或應用程式被移除，核准不會生效（`failed`，原因 `signature_changed` 或 `not_installed`）。`retryAfterMs` 是還要等多久。

```kotlin
val r = health.requestManaged(ManagedRequest().apply { role = ICelHealth.ROLE_BACKGROUND; note = "掃描器橋接" })
when (r.status) {
    ICelHealth.STATUS_APPLIED -> startWork()                   // 已經是受管
    ICelHealth.STATUS_PENDING -> showWaitingForAdmin()         // 之後看 getSelfStatus().request
    ICelHealth.STATUS_DENIED -> retryAfter(r.retryAfterMs, r.reason)
    else -> report(r.reason, r.detail)
}
```

每次申請、核准、拒絕、過期都記在主控台的操作紀錄。你寫的說明會給管理員看，但不寫進紀錄。完整範例見 [`examples/kotlin-health`](../../examples/kotlin-health/)。

## 在一般手機或 Android 模擬器上

那裡 `bindService()` 回 `false`。請讓應用程式照樣能用。[Kahlali SDK Samples](https://github.com/kahlali/kahlali-sample) 示範了一個模擬層，它實作同一組 `ICelXxx.Stub` 介面，畫面程式只要寫一份；用的是模擬層時，徽章會顯示「模擬」。

---

Android 是 Google LLC 的商標。Kahlali 以 Android 開放原始碼專案（AOSP）為基礎。
