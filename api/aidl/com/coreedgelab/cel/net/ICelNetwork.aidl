// Lali 客戶 API — 網路管理（草案 v1，2026-09-03）
//
// 目的：客戶只 maintain 一個 app。平台差異（哪塊板、哪個 Android 版本、
//       介面叫什麼名字、要哪個 signature 權限）盡量收在本介面背後；
//       不支援的能力回 UNSUPPORTED＋原因碼。
//
// 取得方式（客戶 app 端）：
//   Intent i = new Intent("com.coreedgelab.cel.net.ICelNetwork");
//   i.setPackage("com.coreedgelab.celshell");
//   bindService(i, conn, BIND_AUTO_CREATE);
//
// 授權：以 **caller UID** 為準（平台端 allowlist：package + 簽章）。
//       客戶 app 不需要、也不應該持有任何密碼或 token。
//       讀取類方法對所有 allowlist 內的 caller 開放；設定類方法依 allowlist 的 scope。
//
// 版本相容：欄位與方法只加不刪。客戶先呼叫 getInterfaceVersion()，
//           小於自己編譯時的 VERSION 就降級使用（別假設新方法一定在）。
package com.coreedgelab.cel.net;

import com.coreedgelab.cel.net.ApplyResult;
import com.coreedgelab.cel.net.EthernetConfig;
import com.coreedgelab.cel.net.ICelNetworkCallback;
import com.coreedgelab.cel.net.MobileConfig;
import com.coreedgelab.cel.net.NetCapabilities;
import com.coreedgelab.cel.net.MobileDiagnosis;
import com.coreedgelab.cel.net.NetStatus;
import com.coreedgelab.cel.net.RecoveryStatus;
import com.coreedgelab.cel.net.SoftApConfig;
import com.coreedgelab.cel.net.WifiScanEntry;
import com.coreedgelab.cel.net.WifiState;
import com.coreedgelab.cel.net.WifiStationConfig;

/** 網路管理。綁定：action com.coreedgelab.cel.net.ICelNetwork、套件 com.coreedgelab.celshell。授權看呼叫端身分（allowlist），應用程式不持有密碼或 token。只增不刪：先呼叫 getInterfaceVersion()。 @en Network management. Bind with action com.coreedgelab.cel.net.ICelNetwork in package com.coreedgelab.celshell. Calls are authorised by the caller's identity (API allowlist); your app holds no password or token. Read methods throw SecurityException when the caller is not allowed; write methods return STATUS_DENIED. getInterfaceVersion() and getInterfaceHash() are generated and need no authorisation. Interfaces are add-only: check getInterfaceVersion() before calling methods newer than version 1. */
interface ICelNetwork {
    // ★ 不要自己宣告 `const int VERSION`：`aidl_interface` 的版本凍結會**自動產生**
    //   `public static final int VERSION`，自己再寫一份會編譯失敗
    //   （javac: "variable VERSION is already defined"）。客戶端照樣用 ICelNetwork.VERSION。

    /** 已寫入且讀回相符。 @en Written and read back to match. */
    const int STATUS_APPLIED     = 0;
    /** 已接受、平台持續重試，收斂時發 onConfigSettled。不是失敗。 @en Accepted; the platform keeps retrying and calls onConfigSettled when it settles. Not a failure. */
    const int STATUS_PENDING     = 1;
    /** 呼叫端不在 API 允許清單。 @en The caller is not on the API allowlist. */
    const int STATUS_DENIED      = 2;
    /** 這台／這個版本沒有這個能力（容器版的網路寫入一律如此）。 @en Not available on this device or edition (every network write in the container edition). */
    const int STATUS_UNSUPPORTED = 3;
    /** 參數不合法。 @en Invalid parameters. */
    const int STATUS_INVALID     = 4;
    /** 其他失敗，見 detail。 @en Other failure; see detail. */
    const int STATUS_ERROR       = 5;

    // ★ 版本查詢不必自己宣告：stable AIDL（Soong `aidl_interface`）會**自動產生**
    //   `int getInterfaceVersion()` 與 `String getInterfaceHash()`，
    //   而且 `getInterfaceVersion()` 是保留名稱——自己宣告會直接編譯失敗
    //   （aidl: "method getInterfaceVersion() is reserved for internal use"）。
    //   客戶端用法：`if (svc.getInterfaceVersion() >= 2) { …新方法… }`

    /**
     * 這塊板子實際有什麼。★ 決定 UI 要不要出現某功能，用這個，不要用機型字串猜。
     * @en What this device actually has. Use it to decide whether a feature appears in your UI; do not guess from the model name.
     */
    NetCapabilities getCapabilities();

    // ── 讀 ────────────────────────────────────────────────────────────────
    /**
     * 整機快照。輕量，可輪詢，但事件請用 callback。
     * @en Device snapshot. Cheap and safe to poll, but prefer the callback for events.
     */
    NetStatus getStatus();

    /** 目前的乙太網路設定（讀回值）。 @en Current Ethernet settings (read back). */
    EthernetConfig getEthernet();
    /** 目前的熱點設定（讀回值）。 @en Current access point settings (read back). */
    SoftApConfig   getSoftAp();
    /** 目前的行動網路設定（讀回值）。 @en Current cellular settings (read back). */
    MobileConfig   getMobile();
    /** 網路分享是否開著。 @en Whether tethering is on. */
    boolean        isTetheringEnabled();

    /**
     * 註冊後平台會立即送一次 onStatus。同一個 binder 重複註冊視為一次。
     * @en Register for events. The platform sends onStatus right away. Registering the same binder twice counts once.
     */
    void registerCallback(ICelNetworkCallback cb);
    /** 取消註冊。 @en Unregister. */
    void unregisterCallback(ICelNetworkCallback cb);

    // ── 寫 ────────────────────────────────────────────────────────────────
    //
    // 共同契約（★ 三條，實作與客戶都要遵守）：
    //  ① 冪等：傳入與現況相同的設定＝零動作，回 STATUS_APPLIED。可以每次開機都無腦呼叫。
    //  ② 讀回：平台寫完一定讀回確認；只有讀回相符才回 APPLIED。
    //     平台底層多支 API 失敗時是靜默的（例：SIM 未就緒時設 RAT 什麼都不會發生也不丟例外），
    //     所以「呼叫成功」不等於「設定生效」——這一層負責把這個差別變成可見的。
    //  ③ 非同步收斂：回 PENDING 表示平台會持續重試，收斂時發 onConfigSettled。
    //     ⛔ 客戶不要自己寫 retry 迴圈，會和平台的重試打架。
    /** 設定乙太網路（冪等、讀回確認、PENDING 時等 onConfigSettled）。 @en Set Ethernet. Write calls are idempotent (same value = no action, APPLIED), read back before APPLIED, and settle asynchronously after PENDING (wait for onConfigSettled; do not write your own retry loop). */
    ApplyResult setEthernet(in EthernetConfig cfg);
    /** 設定熱點（契約同 setEthernet）。 @en Set the access point (same contract as setEthernet). */
    ApplyResult setSoftAp(in SoftApConfig cfg);
    /** 設定行動網路（契約同 setEthernet）。 @en Set cellular (same contract as setEthernet). */
    ApplyResult setMobile(in MobileConfig cfg);
    /** 開關網路分享（契約同 setEthernet）。 @en Turn tethering on or off (same contract as setEthernet). */
    ApplyResult setTethering(boolean enabled);

    // ── Wi-Fi station（搜尋 + 連線）─────────────────────────────────────────
    //
    // 為什麼這塊要獨立設計，而不是塞進 setXxx()：
    //  ① 掃描是**非同步**的。`WifiManager.startScan()` 只是「請求」，結果幾秒後才由
    //     SCAN_RESULTS_AVAILABLE_ACTION 送達。呼叫 startScan() 後立刻取結果拿到的是
    //     **上一輪的快取**（現行 CelWifi.scan() 正是這個寫法，回的是舊資料）。
    //     所以介面必須是「請求 → callback」，不能是同步 getter。
    //  ② 連線失敗要能分辨原因。「密碼錯」與「連不上」在現場是完全不同的處置，
    //     而 AOSP 只在 supplicant 廣播裡短暫透露一次（EXTRA_SUPPLICANT_ERROR_REASON）。
    //     平台負責抓住並保留在 WifiState.failure。
    //  ③ 掃描頻率有系統限制，而我們剛好豁免（見 getWifiState 註解）。

    /**
     * Wi-Fi 總開關。與連線分開：關掉不會清除保存的站台。
     * @en Wi-Fi switch. Separate from connecting: switching off keeps the saved networks.
     */
    ApplyResult setWifiEnabled(boolean enabled);

    /**
     * 請求一次掃描。非同步：回 STATUS_PENDING 表示已送出；結果經 onWifiScanResults() 送達（約 2-6 秒，依晶片與環境而定）。平台不受 Android 的掃描頻率限制，但每次掃描都會打斷資料傳輸：「重新整理」鈕不要接成連發。
     * @en Request a scan. Asynchronous: STATUS_PENDING means it was sent; results arrive through onWifiScanResults() (about 2-6 s, depending on the chip and surroundings). The platform is not subject to the Android scan throttling, but every scan interrupts traffic: do not wire a refresh button to repeat it.
     */
    ApplyResult startWifiScan();

    /**
     * 最後一次掃描結果（快取，不會掃描）。第一次掃描前是空的：先呼叫 startWifiScan() 並等 callback。呼叫端沒有 ACCESS_FINE_LOCATION 時 BSSID 為空。
     * @en Last scan results (cached; does not scan). Empty before the first scan: call startWifiScan() and wait for the callback. BSSID is empty unless the caller holds ACCESS_FINE_LOCATION.
     */
    WifiScanEntry[] getLastScanResults();

    /**
     * 連線到指定站台。非同步：回 STATUS_PENDING 後，進度與結果經 onWifiStateChanged() 送達（CONNECTING、AUTHENTICATING、OBTAINING_IP、CONNECTED，或 FAILED 加 WifiFailure）。不要輪詢 getWifiState() 判斷是否完成。
     * @en Connect to a network. Asynchronous: after STATUS_PENDING, progress and outcome arrive through onWifiStateChanged() (CONNECTING, AUTHENTICATING, OBTAINING_IP, CONNECTED, or FAILED with a WifiFailure). Do not poll getWifiState() to detect completion.
     */
    ApplyResult connectWifi(in WifiStationConfig cfg);

    /**
     * 忘記（刪除）已保存的站台。目前正連著該站台則會斷線。
     * @en Forget (delete) a saved network. Disconnects if it is the current one.
     */
    ApplyResult forgetWifi(String ssid);

    /**
     * 已保存的站台 SSID 清單（開機會自動連的那些）。
     * @en SSIDs of saved networks (the ones joined automatically at boot).
     */
    String[] getSavedWifiNetworks();

    /**
     * Wi-Fi station 當下狀態（含最後一次失敗原因）。
     * @en Current Wi-Fi station state, including the last failure reason.
     */
    WifiState getWifiState();

    // ── 診斷與自癒（v2 追加，2026-09-04）────────────────────────────────
    //
    // ⛔ 這一區刻意**沒有** modem reboot / SIM 斷電上電 / 手動選網 / 完整頻段掃描。
    //    那些都會讓連線中斷數十秒——包含我們自己的維運隧道，而那正是無人值守設備
    //    最不能失去的東西。它們屬於平台的自癒階梯與維運介面（維運用的本機 REST），
    //    不該讓客戶 app 隨手觸發。

    /**
     * 一次性判讀「行動網路為什麼不通」：平台政策的期望值與實際值，以及應用程式自己拼不出來的結論。見 MobileDiagnosis。
     * @en One-shot "why is cellular not working": the platform's intended policy versus the live value, and conclusions an app cannot assemble itself. See MobileDiagnosis.
     */
    MobileDiagnosis getMobileDiagnosis();

    /**
     * 連線自癒狀態（唯讀）。healthy 為 false 時平台正在跑自癒階梯：停止你自己的重試風暴，顯示狀態並等待；stuck=true 代表要有人到設備現場。刻意沒有觸發任何一級的方法。
     * @en Connection self-healing status (read-only). When healthy is false the platform is running its self-healing ladder: stop your own retry storm, show the state and wait; stuck=true means someone has to go to the device. There is no method to trigger a step, by design.
     */
    RecoveryStatus getRecoveryStatus();
}
