// Lali 客戶 API — 由 NetTypes.aidl 拆出（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.net;

/**
 * 連線失敗的原因。能分辨「密碼錯」與「連不上」；Android 只短暫回報一次，平台替你保留。
 * @en Why a connection failed. Tells "wrong password" apart from "cannot connect"; Android reports this only briefly, and the platform keeps it for you.
 */
@Backing(type="int")
enum WifiFailure {
    /** 沒有失敗。 @en No failure. */
    NONE            = 0,
    WRONG_PASSWORD  = 1,   // ERROR_AUTH_FAILURE_WRONG_PSWD @en Wrong password.
    AUTH_TIMEOUT    = 2,   // ERROR_AUTH_FAILURE_TIMEOUT @en Authentication timed out.
    EAP_FAILURE     = 3,   // ERROR_AUTH_FAILURE_EAP_FAILURE @en EAP authentication failed.
    SSID_NOT_FOUND  = 4,   // 掃不到目標（關機/超出範圍/SSID 打錯） @en Target not found (off, out of range, or the SSID is misspelt).
    ASSOC_REJECTED  = 5,   // AP 拒絕關聯（MAC 過濾 / 連線數滿） @en The access point rejected the association (MAC filter, too many clients).
    DHCP_FAILED     = 6,   // 關聯成功但拿不到 IP @en Associated but no IP address.
    /** 其他原因。 @en Other reason. */
    UNKNOWN         = 7,
}
