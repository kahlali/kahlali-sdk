# Examples

English · [繁體中文](#繁體中文)

One small, self-contained example per API. Each folder builds and runs on its own; its README has the exact commands. The guide explains the background: [docs/](../docs/README.md).

| Folder | API | Language | Needs |
|---|---|---|---|
| [`kotlin-network`](kotlin-network/) | `ICelNetwork`: network status, self-heal state, events | Kotlin | JDK 17+, Android SDK 36 |
| [`kotlin-location`](kotlin-location/) | `ICelLocation`: location capability and state | Kotlin | JDK 17+, Android SDK 36 |
| [`kotlin-device`](kotlin-device/) | `ICelDevice`: managed / locked state, identifiers, restart, clock and time zone | Kotlin | JDK 17+, Android SDK 36 |
| [`kotlin-health`](kotlin-health/) | `ICelHealth`: the app's own state, asking to become a managed app | Kotlin | JDK 17+, Android SDK 36 |
| [`python-rest`](python-rest/) | REST: sign in (incl. 429), status, capabilities, managed apps, Wi-Fi, token renewal, sign out | Python 3.8+ | standard library only |
| [`c-rest`](c-rest/) | REST: sign in and read status | C11 | a C compiler and make, POSIX |
| [`curl`](curl/) | REST: try any endpoint; recipes for capabilities, managed apps, Wi-Fi | POSIX shell | curl |
| [`web-dashboard`](web-dashboard/) | REST + live stream (SSE) in a browser | HTML, JavaScript (+ Python for the dev proxy) | Python 3.8+, a browser |

The Kotlin examples generate the API stubs from `../../api/aidl_api/` through `../../gradle/cel-api.gradle`, so build them inside this repository (or copy those two next to your project, as described in [AIDL usage](../docs/en/03-aidl.md)).

Credentials are never written in the examples: REST examples read the password from a file whose path is in `CEL_PASS_FILE`, or ask for it in a terminal.

## 繁體中文

每個 API 一個小而完整的範例。每個資料夾都能單獨 build、單獨執行；確切指令在各自的 README。背景說明見手冊：[docs/](../docs/README.md#繁體中文)。

| 資料夾 | API | 語言 | 需要 |
|---|---|---|---|
| [`kotlin-network`](kotlin-network/) | `ICelNetwork`：網路狀態、自癒狀態、事件 | Kotlin | JDK 17+、Android SDK 36 |
| [`kotlin-location`](kotlin-location/) | `ICelLocation`：定位能力與狀態 | Kotlin | JDK 17+、Android SDK 36 |
| [`kotlin-device`](kotlin-device/) | `ICelDevice`：受管／鎖定狀態、識別碼、重新開機、時鐘與時區 | Kotlin | JDK 17+、Android SDK 36 |
| [`kotlin-health`](kotlin-health/) | `ICelHealth`：應用程式自己的狀態、申請成為受管 | Kotlin | JDK 17+、Android SDK 36 |
| [`python-rest`](python-rest/) | REST：登入（含 429）、狀態、能力、受管應用程式、Wi-Fi、更新 token、登出 | Python 3.8+ | 只用標準庫 |
| [`c-rest`](c-rest/) | REST：登入並讀狀態 | C11 | C 編譯器與 make、POSIX |
| [`curl`](curl/) | REST：試打任何端點；能力、受管應用程式、Wi-Fi 的常用指令 | POSIX shell | curl |
| [`web-dashboard`](web-dashboard/) | REST＋瀏覽器裡的即時串流（SSE） | HTML、JavaScript（開發代理用 Python） | Python 3.8+、瀏覽器 |

Kotlin 範例透過 `../../gradle/cel-api.gradle` 從 `../../api/aidl_api/` 產生 API stub，所以請在本 repo 裡 build（或照〈[AIDL 使用](../docs/zh-TW/03-aidl.md)〉把這兩個複製到你的專案旁）。

範例裡不寫死任何帳密：REST 範例從檔案讀密碼（檔案路徑放在 `CEL_PASS_FILE`），或在終端機裡詢問。
