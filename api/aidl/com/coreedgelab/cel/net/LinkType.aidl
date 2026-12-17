// Lali 客戶 API — 由 NetTypes.aidl 拆出（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.net;

/**
 * 邏輯鏈路角色。實體介面由平台對應，客戶不需要知道。
 * @en Logical link role. The platform maps physical interfaces to roles; your app does not need interface names.
 */
@Backing(type="int")
enum LinkType {
    /** 未知／沒有。 @en Unknown, or none. */
    UNKNOWN   = 0,
    /** 乙太網路。 @en Ethernet. */
    ETHERNET  = 1,
    WIFI      = 2,   // station（連別人的 AP） @en Wi-Fi station (joined to another access point).
    /** 行動網路。 @en Cellular. */
    CELLULAR  = 3,
    SOFTAP    = 4,   // 本機當 AP @en This device is the access point.
    TUNNEL    = 5,   // 維運隧道（VPN 類）；客戶通常不需要，列出是為了狀態完整 @en Maintenance tunnel (VPN type). Usually not relevant to apps; listed so the status is complete.
}
