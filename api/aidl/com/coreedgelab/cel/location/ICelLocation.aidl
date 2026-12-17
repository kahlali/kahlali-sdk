// Lali 客戶 API — 定位（草案 v1，2026-09-03）
//
// ★★ 這個介面刻意**不提供座標**。
//
//   客戶 app 要位置就用標準 `LocationManager` / Fused —— 那條路本來就會動，
//   包一層只會多一次 IPC、多一個版本相容面，還會製造隱私問題（見下）。
//
//   ⚠️ 隱私紅線（與 Wi-Fi 掃描的 BSSID 同一條）：
//   平台持有 ACCESS_FINE_LOCATION，若代為取座標再轉發給**沒有定位權限**的呼叫端，
//   等於幫它繞過系統的權限閘門。所以座標一律走標準 API，由系統自己檢查呼叫端。
//
//   無人值守裝置的配套是**平台服務，不是 API 方法**：CelShell 身為 Device Owner
//   以 setPermissionPolicy(AUTO_GRANT) 靜默授予客戶 app 定位權限——
//   否則現場沒有人會去按權限對話框。
//
// 那這個介面存在的理由是什麼？補上標準 API 沒有的部分：
//   ① **沒有網路定位的原因**：provider 存不存在、開沒開，標準 `LocationManager.hasProvider()`／
//      `isProviderEnabled()` 就查得到；這裡多回「為什麼沒有」（例如這版不含 GMS）。
//   ② **代切定位總開關**：一般 app 不能切（查可以，`isLocationEnabled()`）；
//      平台與 Device Owner（`DevicePolicyManager.setLocationEnabled`）可以。
//      含 GMS 的版本另有 GMS 私有的 location_accuracy_switch，平台代為維持。
//   ③ **開機時平台自動取一次 fix**：無人值守時沒有人會開地圖 app 觸發定位
//      （app 也可以自己用 `LocationManager.getCurrentLocation()`）。
//
// 取得方式：
//   Intent i = new Intent("com.coreedgelab.cel.location.ICelLocation");
//   i.setPackage("com.coreedgelab.celshell");
package com.coreedgelab.cel.location;

import com.coreedgelab.cel.location.ICelLocationCallback;
import com.coreedgelab.cel.location.LocationCapabilities;
import com.coreedgelab.cel.location.LocationState;

/** 定位能力與開關。刻意不提供座標：座標走標準 LocationManager。綁定：action com.coreedgelab.cel.location.ICelLocation、套件 com.coreedgelab.celshell。 @en Location capability and switches. Deliberately no coordinates: read positions with the standard LocationManager, so the system checks your app's own permission. Bind with action com.coreedgelab.cel.location.ICelLocation in package com.coreedgelab.celshell. Authorisation is the same as ICelNetwork. */
interface ICelLocation {
    // ★ 不要自己宣告 `const int VERSION`：`aidl_interface` 的版本凍結會**自動產生**
    //   `public static final int VERSION`，自己再寫一份會編譯失敗
    //   （javac: "variable VERSION is already defined"）。客戶端照樣用 ICelNetwork.VERSION。

    // status 與 ICelNetwork.ApplyResult 同義，數值刻意對齊，方便共用 UI 處理。
    /** 已套用且讀回相符。 @en Applied and read back to match. */
    const int STATUS_APPLIED     = 0;
    /** 已送出，結果以 onLocationStateChanged 通知。 @en Sent; the result arrives through onLocationStateChanged. */
    const int STATUS_PENDING     = 1;
    /** 呼叫端不在 API 允許清單。 @en The caller is not on the API allowlist. */
    const int STATUS_DENIED      = 2;
    /** 這台沒有這個能力。 @en Not available on this device. */
    const int STATUS_UNSUPPORTED = 3;
    /** 參數不合法。 @en Invalid parameters. */
    const int STATUS_INVALID     = 4;
    /** 其他失敗。 @en Other failure. */
    const int STATUS_ERROR       = 5;

    // ★ 版本查詢不必自己宣告：stable AIDL 會自動產生 getInterfaceVersion()/getInterfaceHash()，
    //   且 getInterfaceVersion() 是保留名稱，自己宣告會編譯失敗。

    /**
     * 這台有什麼定位能力。沒有網路定位服務的映像上 hasNetworkProvider 為 false：收不到 GNSS 訊號的地方（例如室內）就沒有位置，請把依賴網路定位的功能收起來，不要讓它靜默失效。
     * @en Location capabilities of this device. hasNetworkProvider is false on images without a network location provider: where no GNSS signal is received (for example indoors) there is no position, so hide features that depend on network location instead of letting them fail silently.
     */
    LocationCapabilities getCapabilities();

    /**
     * 定位當下狀態（含 GMS 私有旗標與衛星數）。
     * @en Current location state, including satellite counts.
     */
    LocationState getState();

    /**
     * 切換系統定位總開關（需要平台有、應用程式沒有的權限；Device Owner 也可以用 DevicePolicyManager.setLocationEnabled）。冪等：已是要求的狀態就回 APPLIED。
     * @en Switch the system location master switch (needs a permission the platform has and apps do not; a Device Owner can also use DevicePolicyManager.setLocationEnabled). Idempotent: already in the requested state returns APPLIED.
     */
    int setLocationEnabled(boolean enabled);

    /**
     * 立刻取一次定位。非同步：回 STATUS_PENDING；取得定位（或逾時）時呼叫 onLocationStateChanged()；座標請用標準 API（last known location）讀。每次呼叫都會向可用的 provider 請求（正式映像只有 GNSS）；平台會限制呼叫頻率。平台開機時已經取過一次，固定安裝的設備可以不呼叫。
     * @en Ask for one fix now. Asynchronous: returns STATUS_PENDING; when a fix arrives (or times out) onLocationStateChanged() is called; read the position with the standard API (last known location). Each call asks the available providers (GNSS only on release images); calls are rate-limited by the platform. The platform already takes one fix at boot, so a device installed in a fixed place can skip this.
     */
    int requestFix();

    /** 註冊狀態回呼。 @en Register for state changes. */
    void registerCallback(ICelLocationCallback cb);
    /** 取消註冊。 @en Unregister. */
    void unregisterCallback(ICelLocationCallback cb);
}
