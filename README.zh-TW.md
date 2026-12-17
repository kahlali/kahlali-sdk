<p align="center"><img src="docs/assets/kahlali-logo.svg" width="120" alt="Kahlali"></p>

# Kahlali SDK

[English](README.md)

這個 SDK 是給應用程式開發者的。你的應用程式在 Kahlali 裝置上執行時，如果要跟 Kahlali 平台溝通，這裡有介面定義、開發者手冊和範例。

有兩種接法，可以同時使用：

- **AIDL 服務**，給 Android 應用程式用。AIDL 是 Android 上應用程式互相呼叫的標準介面。它提供 `ICelNetwork`（網路）、`ICelLocation`（定位），1.1 起還有 `ICelDevice`（裝置管理）。
- **本機 REST API**，給任何能送 HTTP 請求、讀 JSON 的程式用。

## 需要準備

只要裝你那種連線方式會用到的。每一項都附安裝指令；就算你覺得已經裝了，也照樣執行。

| 軟體（在你的電腦上） | 用在 | 怎麼裝 | 版本 |
|---|---|---|---|
| JDK 與 Android SDK | AIDL、Kotlin 範例 | Android Studio；或 `sudo apt install openjdk-17-jdk`（Ubuntu）／`brew install openjdk@17`（macOS），再加 `sdkmanager "platforms;android-36" "build-tools;36.0.0"` | JDK 17 以上、Platform 36。不用 NDK |
| Python | Python client 與範例 | Ubuntu：`sudo apt install python3`。macOS：`xcode-select --install` | 3.8 以上，只用標準庫 |
| C 編譯器與 make | C client、`shell-api/tests/run.sh` | Ubuntu：`sudo apt install build-essential`。macOS：`xcode-select --install` | C11 |
| bash 與 python3 | `shell-api/tests/run.sh` | 同上 | — |

REST client 連的是 `127.0.0.1:8080`：在主機上跑，或在開了 SSH 通道的電腦上跑。

## 快速開始

用 AIDL 時，從 [release](https://github.com/kahlali/kahlali-sdk/releases) 拿 `cel-api-stubs.jar`，放進你模組的 `libs/`，用 `implementation` 引入。然後綁定服務。以下是 Kotlin：

```kotlin
val i = Intent("com.coreedgelab.cel.net.ICelNetwork").setPackage("com.coreedgelab.celshell")
context.bindService(i, conn, Context.BIND_AUTO_CREATE)
// onServiceConnected：val net = ICelNetwork.Stub.asInterface(binder); net.status.defaultLink …
```

其中 `conn` 是你的 `ServiceConnection`。完整寫法見 [AIDL 使用](docs/zh-TW/03-aidl.md#綁定)。

用 REST 時，[`shell-api/`](shell-api/) 裡的最小 client 會用密碼檔登入，再呼叫裝置上的 API。`CEL_PASS_FILE` 是存你那個帳號密碼的檔案路徑：

```sh
CEL_PASS_FILE=/run/secrets/cel_pw python3 shell-api/python/cel_client.py
make -C shell-api/c && CEL_PASS_FILE=/run/secrets/cel_pw ./shell-api/c/cel_client
shell-api/tests/run.sh        # 離線測試向量；給 CEL_URL＋CEL_PASS_FILE 時也對實機檢查
```

容器裡的應用程式和主機（[RUBIK Pi 3](https://www.rubikpi.ai/) 或 [Raspberry Pi 5](https://www.raspberrypi.com/products/raspberry-pi-5/)，或試用時的 PC、Mac）都連 `http://127.0.0.1:8080`。從另一台電腦連，要先開到主機的 SSH 通道，見[連到哪裡](docs/zh-TW/04-rest.md#連到哪裡)。

[開發者手冊](docs/README.md#繁體中文)裡有 10 分鐘的[快速開始](docs/zh-TW/02-quickstart.md)，在 RUBIK Pi 3 或 Raspberry Pi 5 上的 Kahlali 容器操作。

## 主要限制

- **誰可以呼叫。** 用 AIDL 時，Kahlali 看的是呼叫的應用程式。交給 Kahlali 管理的應用程式一律放行，其他應用程式要在主控台加進 API 允許清單。用 REST 時，你用帳號密碼登入，帳號的角色決定能做什麼。
- **社群版容器。** 網路由主機管理，所以 Wi-Fi 掃描、連線這類寫入呼叫會回「不支援」，讀取可以正常用。
- **只示範裝置本機的明文 HTTP。** 範例只連 `http://127.0.0.1:8080/api/v1`。
- **預設的 `admin` 帳號**只是為了快速開始。正式使用時，請替你的應用程式開一個 `user` 角色的帳號。
- **介面只增不刪。** 已凍結的介面版本永遠不變；在舊裝置上請先查 `getInterfaceVersion()`。

## 看更多

- [詳細說明](docs/details.zh-TW.md)：這一頁沒寫的內容都在這裡。
- [用 AIDL 呼叫平台](docs/details.zh-TW.md#用-aidl-呼叫平台)：自己產生 stub、manifest 要加什麼。
- [REST API](docs/details.zh-TW.md#rest-api)：登入、token 和帳號密碼。
- [開發者手冊](docs/README.md#繁體中文)，以及 [AIDL](docs/zh-TW/reference/aidl.md) 與 [REST](docs/zh-TW/reference/rest.md) 參考。
- [範例](examples/)：每個 API 一個能執行的小範例。
- [Kahlali SDK Samples](https://github.com/kahlali/kahlali-sample)：完整的範例應用程式，也有在手機和模擬器上用的模擬層。

## 授權

你可以任選一種授權：Apache License 2.0（[`LICENSE-APACHE`](LICENSE-APACHE)）或 MIT（[`LICENSE-MIT`](LICENSE-MIT)）。程式可以放進閉源的應用程式。這些授權不包含 Kahlali 名稱與標誌。
Android 是 Google LLC 的商標。Raspberry Pi 是 Raspberry Pi Ltd 的商標。RUBIK Pi 是 Thundercomm 的商標。其他名稱僅用於指明所指的軟硬體，不表示任何合作或背書關係。見 [TRADEMARK.zh-TW.md](https://github.com/kahlali/kahlali-container/blob/main/TRADEMARK.zh-TW.md)。

Raspberry Pi is a trademark of Raspberry Pi Ltd. RUBIK Pi is a trademark of Thundercomm.
