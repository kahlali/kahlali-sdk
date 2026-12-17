// Lali 客戶 API — 由 NetTypes.aidl 拆出（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.net;

/**
 * Wi-Fi 安全型態。一個 AP 可能同時支援多種（例：WPA2/WPA3 transition）。
 * @en Wi-Fi security type. An access point may support several (for example a WPA2/WPA3 transition network).
 */
@Backing(type="int")
enum WifiSecurity {
    /** 未知（連線時＝由平台自動判斷）。 @en Unknown (when connecting: let the platform decide). */
    UNKNOWN   = 0,
    /** 開放網路。 @en Open network. */
    OPEN      = 1,
    WEP       = 2,   // 僅用於辨識既有站台；⛔ 不建議連 @en Only for recognising existing networks; do not connect with it.
    /** WPA2 個人。 @en WPA2 Personal. */
    WPA2_PSK  = 3,
    /** WPA3 個人。 @en WPA3 Personal. */
    WPA3_SAE  = 4,
    EAP       = 5,   // 企業級；v1 不支援連線，只用於標示掃描結果 @en Enterprise. Version 1 only labels scan results; connecting is not supported.
}
