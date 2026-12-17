// Lali 客戶 API — 由 NetTypes.aidl 拆出（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.net;

import com.coreedgelab.cel.net.WifiConnectPhase;
import com.coreedgelab.cel.net.WifiFailure;

/**
 * Wi-Fi station 當下狀態。
 * @en Current Wi-Fi station state.
 */
parcelable WifiState {
    boolean enabled;                // 總開關 @en Wi-Fi switch.
    /** 連線階段。 @en Connection phase. */
    WifiConnectPhase phase;
    WifiFailure failure;            // phase != FAILED 時為 NONE @en NONE unless phase is FAILED.
    @nullable String ssid;          // 目前（或最後嘗試）的 SSID @en Current (or last attempted) SSID.
    /** RSSI（dBm）。 @en RSSI in dBm. */
    int rssi;
    int signalLevel;                // 0-4 @en Signal level 0-4.
    /** 連線速率（Mbps）。 @en Link speed in Mbps. */
    int linkMbps;
    /** IPv4 位址。 @en IPv4 address. */
    @nullable String ipv4;
}
