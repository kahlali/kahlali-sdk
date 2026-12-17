# 7. 常見問題

[手冊目錄](../README.md#繁體中文) · [English](../en/07-faq.md)

**在 Kahlali 上跑我的應用程式一定要用這個 SDK 嗎？**
不用。你的應用程式不需要為 Kahlali 加程式碼。設為受管應用程式後，就由平台監督。但有兩個條件。第一，不能依賴 Google Play 服務。第二，原生函式庫要符合主機：ABI（程式碼針對的處理器類型）和 16 KB 記憶體分頁。見[已知限制](https://github.com/kahlali/kahlali-container/blob/main/docs/details.zh-TW.md#已知限制)。SDK 是給想**看見**平台的應用程式用的：網路與自癒狀態、定位能力、設備狀態。

**AIDL 還是 REST？**
裝置上的 Android 應用程式，用 AIDL。它有型別、有事件回呼，也不用密碼。其他程式用 REST，例如主機上的腳本、Linux 程式、網頁。兩者讀的是同一份平台狀態。

**為什麼 AIDL 不需要密碼？**
平台用 UID、套件名稱與簽章憑證辨識呼叫端。這些由 Android 保證。密碼得存在應用程式裡，就有被別人取出的風險。受管應用程式不必列進清單就允許（例外見〈[呼叫者身分](01-concepts.md#呼叫者身分與-api-允許清單)〉）。其他應用程式要加進允許清單。

**怎麼綁定我的應用程式的簽章憑證？**
在 API 允許清單填 `你的套件:SHA-256`。平台會把實測到的憑證寫進 log，直接複製即可：`adb logcat -d | grep CelApiGuard`。

**Kahlali 更新後我的應用程式會壞嗎？**
不會因為這些介面而壞。它們只增不刪，所以新裝置一定有你的 stub 裡的每個方法。要呼叫第 1 版之後才加入的方法前，先看 `getInterfaceVersion()`。

**我的應用程式也要在一般手機上跑，怎麼辦？**
那裡 `bindService()` 回 `false`。請準備一條替代路徑。[Kahlali SDK Samples](https://github.com/kahlali/kahlali-sample) 有一個模擬層，實作了同一組介面。

**應用程式可以重開 modem 或觸發自癒嗎？**
不行，這是刻意的。那些動作會讓連線中斷數十秒，連維運這台設備用的連線也會斷。應用程式可以讀狀態，並據此反應。

**可以用 Microsoft Intune 或其他 Android Enterprise EMM 管理 Kahlali 設備嗎？**
不能用 Android Enterprise 方式註冊。EMM、MDM 是從遠端集中管理設備的服務。Android Enterprise 註冊需要 Google Play 服務，Kahlali 不含。另外，Kahlali 本身已經是 Device Owner。Device Owner 是 Android 裡能管理整台設備的角色，一台只能有一個。所以要當 Device Owner 的 EMM 或 MDM，目前裝不上。讓外部的 EMM 接手這個角色的做法，我們還沒驗證。接受 AOSP 設備的 EMM 也一樣。而且 Intune 的 AOSP 模式只接受[它列出的機型](https://learn.microsoft.com/en-us/intune/fundamentals/aosp-supported-devices)。需要集中管理的話，請先[來信](https://github.com/kahlali/kahlali-container/blob/main/docs/details.zh-TW.md#合作)談整合。

**Kahlali 有網路（Wi-Fi／基地台）定位嗎？**
沒有。AOSP 本身沒有網路定位服務，Kahlali 也不含 Google 服務。所以只有 GNSS，也就是 GPS 這類衛星定位。收不到衛星訊號的地方，例如室內，就沒有位置。`ICelLocation.getCapabilities()` 會回報這一點（`hasNetworkProvider = false`）。容器版連 GNSS 也沒有。

**為什麼 `ICelLocation` 不給座標？**
座標走標準的 `LocationManager`，這樣 Android 會檢查你的應用程式自己的定位權限。否則平台等於把位置交給沒有權限的應用程式。

**為什麼 Wi-Fi 掃描結果的 BSSID 是空的？**
同一個原因。BSSID 是 Wi-Fi 基地台的識別碼，可以反推位置。你的應用程式持有 `ACCESS_FINE_LOCATION` 時才會填。

**受管應用程式的崩潰紀錄在哪？**
在應用程式裡，用 `ActivityManager.getHistoricalProcessExitReasons()`。在裝置上，看主控台的應用程式終止紀錄與操作紀錄。

**可以從另一台電腦呼叫 REST API 嗎？**
可以，經 SSH 通道到主機。不要把 8080 開在不信任的網路上，因為主控台用明文 HTTP。

**可以從別的網站上的網頁呼叫 REST API 嗎？**
不能直接呼叫，因為 API 不送 CORS 標頭。請讓網頁跟 API 同源，或經過反向代理。見〈[第 5 章](05-web-ui.md)〉。

**有 REST API 的 Java／Kotlin 函式庫嗎？**
沒有。它就是 HTTP＋JSON。需要的話，可以用 `openapi/openapi.json` 產生 client。

**GPIO、UART、I2C 呢？**
工業 IO 不在社群版裡。特定設備的介面隨整合版提供。

**有日文版手冊嗎？**
規劃中。

---

Android 是 Google LLC 的商標。Kahlali 以 Android 開放原始碼專案（AOSP）為基礎。
