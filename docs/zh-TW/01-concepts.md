# 1. 概念

[手冊目錄](../README.md#繁體中文) · [English](../en/01-concepts.md)

Kahlali 以 Android 開放原始碼專案（AOSP）為基礎，為單一用途的設備而做。你管理的應用程式崩潰或卡住時，Kahlali 會自動把它恢復運行；受管應用程式可以是一個，也可以是多個。這一章說明 API 背後的幾個概念。崩潰和 ANR 不需要你的應用程式寫任何程式就會處理。Android 判定不到的卡住，平台也看不到，例如背景工作執行緒停住了，畫面卻還有回應。用移植包做的 Python 程式，可以用 `cel_port.alive()` 回報自己還活著。原生 Android 應用程式在 1.0.x 沒有這樣的介面。API 讓應用程式**看得到**這些機制，並據此反應。

## 受管應用程式

這台設備就是為了跑**受管應用程式**而存在。它由管理者選定，可以有一個或多個。系統裡有一個叫 Kahlali Guard 的元件，負責監督每一個受管應用程式。它的內部名稱是 CelShell，套件是 `com.coreedgelab.celshell`。本手冊稱它為「平台」。API、屬性和套件名稱裡的 cel 或 Cel（例如 `ICelNetwork`、`ro.cel.api.clients`），指的都是這個平台，不是另一個產品。

- 應用程式崩潰或卡住時，平台會重新啟動它。卡住指的是 ANR（Application Not Responding），也就是 Android 判定應用程式沒有回應。重啟有退避與冷卻：每次重啟前等得越來越久，連續失敗太多次就先暫停一段時間。所以不會陷入不停重啟的迴圈。被訊號結束也算崩潰。鎖定時，應用程式因為其他原因被殺掉，也會重新啟動。解除鎖定時，有人關掉或強制停止它，或系統為了騰出記憶體結束它，它就維持關著。
- **不要讓應用程式自己重啟自己**，也不要用鬧鐘或看門狗再把它打開。鎖定時，應用程式的程序只要結束一次，平台就記一次失敗：崩潰、被殺、應用程式自己結束，都算。只有兩種不算：應用程式更新，和管理者的刻意停止。失敗反覆發生時，平台會先等一段時間再打開應用程式（退避與冷卻），也可能重開 Android（[預設值](https://github.com/kahlali/kahlali-container/blob/main/docs/defaults.zh-TW.md)）。解除鎖定時，在預設設定下，只有崩潰、ANR 或被訊號結束才算。鎖定時要重啟，就讓程序結束一次（或崩潰），交給 Kahlali 重新打開，不要自己再開。解除鎖定時，正常結束不會被拉回，崩潰才會。
- **刻意停止**是指管理者呼叫 `POST /api/v1/managed/stop`。平台不會自己撤銷這個停止，重開機後也一樣。應用程式會一直停著，直到管理者恢復它：按主控台的「恢復」鈕，或呼叫 `POST /api/v1/managed/resume`。
- 受管應用程式呼叫 AIDL 介面，不用另外列進 API 允許清單。例外是清單裡已經有它的一筆：那就照那一筆，綁了簽章的話簽章要相符。REST 一律要用帳號登入（見〈[呼叫者身分](#呼叫者身分與-api-允許清單)〉）。

**一個或多個。** 受管應用程式有多個時，最多只有一個是**前景**受管應用程式，預設是清單第一個。畫面上保持的是它，鎖定時鎖在它上面，進入維護時停止的也是它。其他的是**背景**受管應用程式。它們的監督方式相同，崩潰、退避與冷卻的計算都一樣。但 Kahlali 啟動它們時不開畫面，不會把它們帶到前景，維護期間也照常執行。`GET /api/v1/managed` 以 `foreground` 與 `background[]` 列出它們（[REST 使用](04-rest.md#常用操作)）。我們已經在容器版上用測試程式驗過背景角色，用的是 [RUBIK Pi 3](https://www.rubikpi.ai/) 上發布前的 `-user` 映像。本手冊其他地方說「受管應用程式」，指的是前景那一個。

管理者在網頁主控台（**應用 › 受管應用程式**）選定受管應用程式，或在那裡上傳 APK。你的應用程式不需要自己登記。用 API 登記還在規劃中，見〈[即將推出](08-coming-soon.md)〉。

## 鎖定與解除

| | 解除（新設備一開始的狀態） | 鎖定 |
|---|---|---|
| 畫面 | 一般 Android 主畫面。可以開任何應用程式 | 只有受管應用程式（kiosk：畫面上只有它） |
| 受管應用程式的監督 | 每次開機開一次。崩潰或 ANR 後拉回。有人關掉、強制停止，或系統為了騰出記憶體結束它時，不拉回。有人離開它時，不會被拉回前景 | 保持在前景，但開著唯讀主控台、或受管應用程式開的其他應用程式在前景時除外。崩潰、ANR 或被殺掉都拉回，有退避與冷卻 |

容器版做完設定精靈，會自動鎖定一次，鎖在全螢幕網頁上；之後由管理者把網頁換成你的應用程式（[畫面長怎樣](https://github.com/kahlali/kahlali-container/blob/main/README.zh-TW.md#鎖定之後的畫面)）。只有管理者能切換。你的應用程式在兩種模式下行為一樣，所以不要依賴「一定在鎖定中」。鎖定時按 **Home** 鍵，看到的是唯讀主控台。任何修改都要登入。

## 維護模式

現場技師可以暫時把鎖定中的設備帶出 kiosk，這就是**維護模式**。它需要在裝置螢幕上用本機帳號（管理者或工程師）登入。在容器映像上，3 秒內連點裝置畫面右上角 5 下，就會跳出帳密畫面。這個功能預設打開。設定與怎麼關掉，見容器的〈[預設值](https://github.com/kahlali/kahlali-container/blob/main/docs/defaults.zh-TW.md#android-的確認維護與鎖定提示)〉。

維護期間，受管應用程式會停止，**不會**自動拉回。結束維護後，它會再啟動。裝置畫面沒有任何輸入、主控台也沒有任何變更，達 30 分鐘時，維護會自己結束並重新鎖定。結束前會先倒數。參數是 `maint_idle_min`。`GET /api/v1/status` 回傳 `"maint": true|false`。

對你的應用程式來說，維護期間被停止是預期行為，不是崩潰。照一般 Android 方式保存狀態（`onPause`、`onStop`），這樣維護結束後，才能從原本的狀態接著做。

## 自癒

自癒有兩種，彼此獨立：

1. **應用程式自癒**就是上面說的受管應用程式監督。不需要呼叫任何東西。應用程式可以用標準的 `ActivityManager.getHistoricalProcessExitReasons()` 讀自己的結束紀錄。[Kahlali SDK Samples](https://github.com/kahlali/kahlali-sample) 有示範。
2. **連線自癒**只在由 Kahlali 管理網路的設備上運作。對外連線中斷時，平台會執行復原階梯，也就是依序嘗試的一串步驟：重新套用設定、radio 或 SIM 斷電再上電……最多到整機重開，而且有上限。應用程式可以用 `ICelNetwork.getRecoveryStatus()` 與 `onRecoveryStateChanged` 回呼**讀取**狀態。執行期間，應用程式應該暫停自己的重試。應用程式不能觸發任何一級，因為那些動作會讓連線中斷數十秒。

容器版的網路由主機管理，所以連線自癒階梯不會在容器裡執行。因為階梯沒有在跑，`getRecoveryStatus()` 一律回報連線健康、沒有進行中的步驟。這個值不會跟著主機的連線變：主機斷網時，它也一樣回報健康。

## 執行期權限

應用程式要用某些功能（例如相機、定位）之前，Android 會先問螢幕前的人。這叫執行期權限。裝置旁沒有人按「允許」，所以由 Kahlali 代答。它用的是 Android 標準的 Device Owner 權限政策。Device Owner 是 Android 裡能管理整台設備的角色，一台設備只有一個，在 Kahlali 上由 Kahlali 擔任。

- **受管應用程式**：manifest 宣告的 dangerous 權限，全部由平台授予。dangerous 權限是 Android 平常要跳對話框請使用者同意的權限，例如相機、位置。設定裡會顯示「由貴機構管理」。不要依賴 `requestPermissions()` 的對話框，需要什麼就在 manifest 宣告。
- **其他應用程式**：預設拒絕。社群版在鎖定時套用。解除鎖定後，照一般 Android 由螢幕前的人回答。整合版一律套用。管理者可以用參數 `perm_allow` 放行指定的應用程式；只放行區網存取的話，用 `perm_localnet_allow`。
- **Android 17、target SDK 37 的區網存取**：有些應用程式會連區網位址，像是私有 IPv4、link-local、multicast、broadcast。例如 IP 相機、走 Modbus TCP 的 PLC、區網裡的 MQTT broker，或 UDP 探索。這些應用程式需要 `android.permission.ACCESS_LOCAL_NETWORK`。請在 manifest 宣告它。受管應用程式會自動取得。**沒有這項權限時，TCP 連線會逾時，不會出現權限錯誤。** UDP 傳送則回 `EPERM`。看起來就像設備離線。從區網連進應用程式自己監聽的 socket，也一樣會被擋。以下不受影響：`127.0.0.1`（含 Kahlali REST API）、AIDL、外網、DNS。target SDK 36 以下的應用程式，以及 Android 16 的裝置，也不受影響。

平台代使用者做的每一個決定都有紀錄，包括權限、USB、VPN、偵錯金鑰和崩潰對話框。管理者可以用 `GET /api/v1/managed/supervisor/decisions` 匯出。

## 呼叫者身分與 API 允許清單

Kahlali 的 AIDL API 認的是**誰在呼叫**，不用密碼。REST API 不一樣：要用帳號密碼換 token，見下面。

- **AIDL** 是 Android 上應用程式呼叫另一個應用程式裡服務的標準方式。這時平台看的是呼叫端應用程式的 UID → 套件名稱 → 簽章憑證。（UID 是 Android 分給每個應用程式的使用者 ID。）你的應用程式不持有任何密碼或 token。受管應用程式不必列進清單（見下面第一點）。其他應用程式要列在 **API 允許清單**上。管理者可以在主控台設定（**應用 › 應用程式權限 › API 允許清單**），或呼叫 `PUT /api/v1/api-clients`。每一筆是一個套件名稱，也可以用 `套件名稱:SHA-256` 綁定它的簽章憑證。沒有綁定時，平台會把實測到的 SHA-256 寫進 log，方便你複製。
  - 受管應用程式不必列進清單就允許。但如果清單裡已經有它的一筆，就以那一筆為準：那一筆綁了簽章，簽章就必須相符，否則拒絕；沒有綁，就照樣允許。例如部署設定可能把受管應用程式綁到它的簽章。
  - 從主控台或 `PUT /api/v1/api-clients` 寫入的清單，總長上限是 4000 字元，大約放得下 40 筆綁 SHA-256 的項目（每筆是套件名稱、`:` 與 64 位十六進位）。部署設定也可以設一份清單，也就是建置映像時設定的 `ro.cel.api.clients` 屬性。現場寫入的清單有值時，會取代部署設定的清單。寫入空清單，就回到部署設定的清單。
- **REST**：用帳號密碼換一張 Bearer token。token 有效 12 小時，可以延長。在 Android 上，Android 重新啟動時 token 也會結束。每個帳號有一個**角色**，決定能做什麼。請給你的程式一個專屬帳號，不要共用 admin。見〈[REST 使用](04-rest.md#帳號與角色)〉。

沒有權限的呼叫一定看得出來：AIDL 讀取方法丟 `SecurityException`，AIDL 寫入方法回 `STATUS_DENIED`，REST 回 HTTP 401 或 403。

## 社群版與整合版

| | 社群版（本 SDK，容器預覽版） | 整合版 |
|---|---|---|
| 在哪裡跑 | RUBIK Pi 3 或 [Raspberry Pi 5](https://www.raspberrypi.com/products/raspberry-pi-5/) 上的 Android 16 容器（板子上是展示與試用），或試用時在 x86_64 PC、Apple silicon 的 Mac 上（見 [kahlali-container](https://github.com/kahlali/kahlali-container)） | 針對特定設備建置，另簽合約 |
| 介面 | `ICelNetwork`、`ICelLocation`、`ICelDevice`、客戶 REST 端點 | 同一套介面，加上該設備的能力與介面 |
| 網路 | 由主機管理。網路**讀取**照常。網路**寫入**回 `STATUS_UNSUPPORTED`（AIDL，detail 為 `managed_by_host`）或 HTTP 409 `managed_by_host`（REST） | 由 Kahlali 管理。寫入會套用並讀回確認 |
| 本版沒有的功能 | REST 回 HTTP 501 `not_in_edition` | — |

應用程式照介面寫一次就好。畫面要顯示什麼，由 `getCapabilities()` 與狀態碼決定，不要看機型或版本名稱。這樣同一個 APK 兩邊都能用。

## 版本與相容

介面**只增不刪**。凍結的 AIDL 版本永遠不變。新方法與新欄位會在新版本出現，`getInterfaceVersion()` 告訴你裝置實作的是哪一版。有些 REST 端點標為客戶端點，有些回應欄位列為一定會有。這些都不會被刪除。見〈[AIDL 使用](03-aidl.md#版本與優雅降級)〉。

---

Android 是 Google LLC 的商標。Kahlali 以 Android 開放原始碼專案（AOSP）為基礎。
