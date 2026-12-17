// Lali 客戶 API — 由 NetTypes.aidl 拆出（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.net;

import com.coreedgelab.cel.net.WifiSecurity;

/**
 * 掃描到的一個 Wi-Fi 站台。
 * @en One Wi-Fi network found by a scan.
 */
parcelable WifiScanEntry {
    /** 網路名稱。 @en Network name. */
    String ssid;
    /**
     * BSSID（AP 的 MAC）。預設為空：只有呼叫端應用程式自己持有 ACCESS_FINE_LOCATION 時才填，因為 BSSID 可以推出位置，Android 用定位權限保護它。
     * @en BSSID (the access point's MAC). Empty by default: it is filled only when the calling app itself holds ACCESS_FINE_LOCATION, because a BSSID can reveal location and Android protects it with the location permission.
     */
    @nullable String bssid;
    /**
     * 此 AP 支援的安全型態（可能多個）。
     * @en Security types this access point supports (may be several).
     */
    WifiSecurity[] security;
    /**
     * 原始 RSSI（dBm，負值）。
     * @en Raw RSSI in dBm (negative).
     */
    int rssi;
    /**
     * 正規化訊號格數 0-4，直接可畫 UI。
     * @en Normalised signal level 0-4, ready for UI.
     */
    int signalLevel;
    /** 頻率（MHz）。 @en Frequency in MHz. */
    int frequencyMhz;
    /**
     * "2.4GHz" | "5GHz" | "6GHz" | ""。
     * @en "2.4GHz", "5GHz", "6GHz" or "".
     */
    @nullable String band;
    /**
     * 這個 SSID 是否為目前已連線的站台。
     * @en This SSID is the one currently connected.
     */
    boolean connected;
    /**
     * 是否已存過（曾成功連線 / 有保存的憑證）。
     * @en Saved (connected before / credentials stored).
     */
    boolean saved;
}
