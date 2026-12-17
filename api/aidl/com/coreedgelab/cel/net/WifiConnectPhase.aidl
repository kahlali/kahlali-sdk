// Lali 客戶 API — 由 NetTypes.aidl 拆出（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.net;

/**
 * Wi-Fi 連線狀態機。
 * @en Wi-Fi connection state machine.
 */
@Backing(type="int")
enum WifiConnectPhase {
    DISABLED       = 0,   // Wi-Fi 總開關關閉 @en Wi-Fi is switched off.
    IDLE           = 1,   // 開著但沒在連 @en On, not connecting.
    /** 掃描中。 @en Scanning. */
    SCANNING       = 2,
    CONNECTING     = 3,   // 關聯中 @en Associating.
    /** 認證中。 @en Authenticating. */
    AUTHENTICATING = 4,
    OBTAINING_IP   = 5,   // DHCP @en Getting an address (DHCP).
    /** 已連線。 @en Connected. */
    CONNECTED      = 6,
    FAILED         = 7,   // 見 WifiState.failure @en Failed; see WifiState.failure.
}
