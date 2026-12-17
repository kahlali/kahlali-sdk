# Kahlali SDK：詳細說明

[English](details.md)

這一頁是 [README](../README.zh-TW.md) 沒寫進去的細節。請先看 README。

## 兩種接法

有兩種接法，可以同時使用：

- **AIDL 服務**，給 Android 應用程式用。AIDL 是 Android 上應用程式互相呼叫的標準介面。Java、Kotlin 都能用，.NET 要透過 binding。
- **本機 REST API**，給任何能送 HTTP 請求、讀 JSON 的程式用。

AIDL 服務這邊有兩個介面：

- `ICelNetwork`：網路狀態、連線自癒狀態、Wi-Fi 掃描。連線自癒是指斷線後自動恢復連線。社群版容器的網路由主機管理，所以掃描、連線這類寫入呼叫會回「不支援」，讀取可以正常用。
- `ICelLocation`：定位能力。
- `ICelDevice`（1.1 起）：重新開機、裝置識別碼、時鐘與時區、自己的受管／鎖定狀態。只給受管應用程式。

[`api/`](../api/) 裡是已凍結的 AIDL 定義，另外附一份 Gradle 腳本，可以把它轉成 Java stub。stub 是你的應用程式用來呼叫這些服務的程式碼。

REST API 這邊有：

- [`openapi/openapi.json`](../openapi/openapi.json)：`/api/v1` 裡給應用程式用的那一部分，以 OpenAPI 格式描述。
- [`shell-api/`](../shell-api/)：Python 和 C 的最小 client。

介面只會增加，不會刪除。已凍結的介面版本永遠不變，新方法會放進新版本。stub 會告訴你裝置實作的是哪一版（`getInterfaceVersion()`）。這樣你的應用程式在舊裝置上可以少用一些功能，照樣正常執行。

## 開發者手冊與範例

- **[開發者手冊](README.md#繁體中文)**：內容有概念說明、10 分鐘[快速開始](zh-TW/02-quickstart.md)（在 RUBIK Pi 上的 Kahlali 容器）、AIDL 與 REST 的用法、用 REST API 自己做畫面、錯誤碼、常見問題。另有 [AIDL](zh-TW/reference/aidl.md) 與 [REST](zh-TW/reference/rest.md) 參考，由 `tools/gen-reference.py` 從本 repo 的檔案產生。
- **[範例](../examples/)**：每個 API 都有一個能執行的小範例。有 Kotlin（網路、定位）、Python、C、curl，還有一個純 HTML 加 JavaScript 的儀表板。

## 用 AIDL 呼叫平台

每個 [release](https://github.com/kahlali/kahlali-sdk/releases) 都附一份 stub jar（`cel-api-stubs.jar`）。把它放進你模組的 `libs/`，用 `implementation` 引入。不要用 `compileOnly`，因為 stub 要打包進你的 APK。

你也可以從本 repo 的凍結 AIDL 自己產生同一份 stub。把 `gradle/cel-api.gradle` 和 `api/aidl_api/` 拷進你的專案，兩者的相對位置保持不變。然後在 Android 模組裡加上：

```groovy
apply from: '../gradle/cel-api.gradle'   // 從 api/aidl_api/<模組>/<版本>/ 產生 ICelNetwork／ICelLocation／ICelDevice
```

這只需要 Android SDK build-tools 裡的 `aidl`。執行 `./gradlew :<模組>:celApiStubsJar` 會產生一份獨立的 `cel-api-stubs.jar`。

用 Kotlin 綁定服務的程式碼在 [README](../README.zh-TW.md#快速開始)。

在 manifest 加上 `<queries><package android:name="com.coreedgelab.celshell"/></queries>`。這是 Android 宣告要用其他套件的標準做法。在 Kahlali 上，少了它也看得到平台套件。

平台依**呼叫端的身分**決定要不要放行，依序看 UID、套件名稱和簽章。交給 Kahlali 管理的應用程式一律放行。其他應用程式要在主控台加進允許清單。你的應用程式不需要持有任何密碼或 token。

完整範例見 [Kahlali SDK Samples](https://github.com/kahlali/kahlali-sample)，裡面也有在手機和模擬器上用的模擬層。

## REST API

- 預設位址是 `http://127.0.0.1:8080/api/v1`，也就是裝置本機。範例只示範本機的明文 HTTP。
- 先用 `POST auth/login` 登入，換到一個 Bearer token。token 有效 12 小時（見 `expires_in`）。到期前用 `POST auth/refresh` 換新的。
- 帳號密碼有兩種給法。第一種是 `CEL_USER`（預設 `admin`）加上 `CEL_PASS_FILE`。`CEL_PASS_FILE` 是密碼檔的路徑，密碼不要放在指令列或環境變數裡。第二種是直接給 `CEL_TOKEN`。
- 預設的 `admin` 只是為了讓你快速開始，剛設定完時只有這個帳號。正式使用時，請替你的應用程式開一個 `user` 角色的帳號，再把 `CEL_USER` 設成它。

執行這些 client 的指令在 [README](../README.zh-TW.md#快速開始)。

Python client 只用標準庫（Python 3.8 以上）。C client 只用 POSIX socket。

更完整、能直接執行的範例在 [`examples/python-rest`](../examples/python-rest/) 和 [`examples/curl`](../examples/curl/)。`python-rest` 示範登入、更新 token、平台能力（capabilities）、交給 Kahlali 管理的應用程式、Wi-Fi 和錯誤處理，只用標準庫。常用的呼叫和要注意的地方整理在[常用操作](zh-TW/04-rest.md#常用操作)。沒設定 `CEL_PASS_FILE` 時，這兩個範例會在終端機問你密碼，輸入時不會顯示。

## 授權

你可以任選一種授權：Apache License 2.0（[`LICENSE-APACHE`](../LICENSE-APACHE)）或 MIT（[`LICENSE-MIT`](../LICENSE-MIT)）。程式可以放進閉源的應用程式。這些授權不包含 Kahlali 名稱與標誌。

Android 是 Google LLC 的商標。Kahlali 以 Android 開放原始碼專案（AOSP）為基礎。其他名稱屬於各自的擁有者，只用來指明 Kahlali 搭配的軟硬體。見 [TRADEMARK.zh-TW.md](https://github.com/kahlali/kahlali-container/blob/main/TRADEMARK.zh-TW.md)。
