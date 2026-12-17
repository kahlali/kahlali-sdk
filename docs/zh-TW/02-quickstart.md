# 2. 快速開始：讓你的應用程式讀到網路狀態

[手冊目錄](../README.md#繁體中文) · [English](../en/02-quickstart.md)

這一章你會 build 一個小應用程式，放到 Kahlali 容器上執行。容器跑在 [RUBIK Pi 3](https://www.rubikpi.ai/) 或 [Raspberry Pi 5](https://www.raspberrypi.com/products/raspberry-pi-5/) 上，試用時也可以跑在 PC 或 Mac 上。這個應用程式會綁定 Kahlali 平台，讀出網路狀態，並監聽變化。大約要 10 分鐘，另加第一次 Gradle 下載的時間。用的應用程式是 [`examples/kotlin-network`](../../examples/kotlin-network/)。

## 開始之前

| 需要 | 說明 |
|---|---|
| 已設定好的 **Kahlali 容器**，跑在 RUBIK Pi 3 或 Raspberry Pi 5 上（或試用時在 PC、Mac 上） | 照 [kahlali-container](https://github.com/kahlali/kahlali-container) 的 Quick start 做。啟動容器，以 `admin` 登入主控台，設新密碼，完成設定精靈。 |
| **adb** 已連上。adb 是 Android 的命令列工具，用來安裝應用程式、讀 log | 在跑 adb 的那台電腦上執行 `adb connect 127.0.0.1:5555`：主機本身，或照那份說明開了 SSH 通道的電腦。`adb devices` 會顯示 `device`。 |
| **開發電腦**：JDK 17 以上、Android SDK（Platform 36、Build-Tools 36.0.0） | Android Studio 會一起裝好。不需要 NDK。建置工具 Gradle 要知道 SDK 在哪。用 `export ANDROID_HOME=$HOME/Library/Android/sdk`（macOS）或 `export ANDROID_HOME=$HOME/Android/Sdk`（Linux），或在 `local.properties` 寫 `sdk.dir=…`。 |
| **git**，第一次 build 要能連網 | 第一次 build 會下載 Gradle（約 150 MB），也會從 Google Maven 與 Maven Central 下載 Android Gradle Plugin 和它的相依套件。 |

下面的指令都在開發電腦上執行。如果 adb 在另一台電腦，把 APK 複製過去。

## 1. Build 範例

```sh
git clone https://github.com/kahlali/kahlali-sdk.git
cd kahlali-sdk/examples/kotlin-network
./gradlew :app:assembleDebug
```

產物是 `app/build/outputs/apk/debug/app-debug.apk`。你的應用程式透過 API stub 呼叫平台，stub 就是 `ICelNetwork` 這類 Java 類別。build 時會從 `api/aidl_api/` 裡凍結的 AIDL 檔產生它們。不用另外安裝任何東西。

## 2. 安裝並執行一次

```sh
adb install -r app/build/outputs/apk/debug/app-debug.apk
adb logcat -c
adb shell am start -n com.example.cel.network/.MainActivity
adb logcat -d -s CelExample
```

最後一個指令會印出應用程式寫進 Android log 的內容，這個 log 叫 logcat。會看到：

```text
I CelExample: ICelNetwork: device implements v1, this app was built against v1
I CelExample: NOT AUTHORIZED: add com.example.cel.network to the API allowlist (console: Apps > App permissions > API allowlist), or make it the managed app. (…)
```

這是預期的。應用程式已經連到平台，因為查版本不需要授權。但它還沒被允許讀取。Kahlali 看應用程式是誰來決定放不放行，所以下一步是允許這支應用程式。

## 3. 允許這支應用程式

打開網頁主控台（`http://127.0.0.1:8080`），以 `admin` 登入。到 **應用 › 應用程式權限 › API 允許清單**，加入 `com.example.cel.network`，然後儲存。立即生效。

也可以在 shell 裡做，用 [curl 範例](../../examples/curl/)，再配一個存放 admin 密碼的檔案：

```sh
cd ../..     # 回到 kahlali-sdk 目錄
CEL_PASS_FILE=path/to/admin-password-file examples/curl/cel.sh PUT api-clients '{"clients":"com.example.cel.network"}'
```

`PUT api-clients` 會**取代**現場清單。如果已經允許過其他應用程式，要全部列出，用逗號分隔。受管應用程式不必列（例外見〈[呼叫者身分](01-concepts.md#呼叫者身分與-api-允許清單)〉）。

## 4. 再執行一次

```sh
adb logcat -c
adb shell am start -S -n com.example.cel.network/.MainActivity
adb logcat -d -s CelExample
```

這次：

```text
I CelExample: ICelNetwork: device implements v1, this app was built against v1
I CelExample: capabilities: ethernet=true wifi=false cellular=false
I CelExample: default link: ETHERNET
I CelExample:   ETHERNET up=true connected=true validated=true default=true ipv4=172.17.0.5/16
I CelExample: self-heal: healthy (last action NONE)
I CelExample: listening for network events
I CelExample: event: status, default=ETHERNET, 1 link(s)
```

位址依你的 Docker 網路而定。同樣的內容也會顯示在裝置螢幕上。要看螢幕，可以用 [scrcpy](https://github.com/Genymobile/scrcpy)，它會把 Android 畫面顯示在你的電腦上。

## 剛才發生了什麼

1. `bindService(Intent("com.coreedgelab.cel.net.ICelNetwork").setPackage("com.coreedgelab.celshell"))` 連到平台。manifest 宣告了 `<queries><package android:name="com.coreedgelab.celshell"/></queries>`。這是 Android 11 以後讓別的套件看得到的標準做法。在 Kahlali 上少了它，平台套件也看得到，但還是留著，見〈[AIDL 使用](03-aidl.md#manifest套件可見性)〉。
2. `getInterfaceVersion()` 告訴應用程式，裝置實作的是哪一版介面。
3. `getCapabilities()`、`getStatus()`、`getRecoveryStatus()` 是讀取呼叫。在應用程式被允許之前，它們會丟 `SecurityException`。
4. `registerCallback()` 訂閱事件。平台馬上送了一次 `onStatus`。

下一步，〈[AIDL 使用](03-aidl.md)〉會逐一說明這些呼叫。[`examples/`](../../examples/) 有其他範例：定位、Python、C、curl、網頁。要把自己的應用程式設成受管應用程式，並把設備鎖定在它上面，見 kahlali-container Quick start 第 5 步。

## 結果不一樣時

| 看到 | 原因 | 處理 |
|---|---|---|
| `bindService returned false: Kahlali platform not found` | 不是 Kahlali 裝置 | 查 `adb shell pm path com.coreedgelab.celshell`：Kahlali 上會印出路徑 |
| build 時 `SDK location not found` | Gradle 不知道 Android SDK 在哪 | 設 `ANDROID_HOME`，或 `local.properties` 的 `sdk.dir` |
| 第 3 步之後還是 `NOT AUTHORIZED` | 套件名稱打錯，或綁定的憑證不符 | 看 `adb logcat -d` 裡的 `CelApiGuard`：會寫出套件名與實測 SHA-256 |
| `adb: no devices/emulators found` | adb 沒連上 | `adb connect 127.0.0.1:5555` |
| `more than one device/emulator` | adb 還看得到其他裝置 | `export ANDROID_SERIAL=127.0.0.1:5555`，或 `adb -s 127.0.0.1:5555 …` |
| `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | 裝置上裝的是別台電腦 build 的版本，用的是另一把 debug 簽章 | 先 `adb uninstall com.example.cel.network` 再裝 |

更多見〈[錯誤碼與疑難排解](06-errors.md)〉。
