// Lali 客戶 API — 由 NetTypes.aidl 拆出（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.net;

import com.coreedgelab.cel.net.LinkType;

/**
 * 單一鏈路的當下狀態。全部欄位皆為讀回值，不是「期望值」。
 * @en Current state of one link. Every field is a read-back value, not a requested value.
 */
parcelable LinkStatus {
    /** 邏輯鏈路角色。 @en Logical link role. */
    LinkType type;
    /**
     * 實體介面名，僅供顯示/除錯。⛔ 不要拿來做邏輯判斷。
     * @en Kernel interface name, for display and debugging only. Do not base logic on it.
     */
    @nullable String physicalName;
    /**
     * 硬體/驅動存在（不代表有線插著）。
     * @en The hardware or driver exists (a cable is not necessarily plugged in).
     */
    boolean present;
    /**
     * L2 link up。
     * @en Layer-2 link is up.
     */
    boolean up;
    /**
     * 取得 IP 位址且路由就緒。
     * @en Has an IP address and routes are ready.
     */
    boolean connected;
    /**
     * 系統認定這條鏈路能通到外面（NET_CAPABILITY_VALIDATED）。設備若設成不做連線探測（封閉網路可能這樣設定），這個值恆為 true、不做任何探測：要知道你的伺服器到不到得了，就連它一次；不要只信這個旗標。
     * @en The system considers this link able to reach the outside (NET_CAPABILITY_VALIDATED). On devices configured without connectivity probing (closed networks may be set up this way) this is always true without any probe: to know that your server is reachable, connect to it; do not rely on this flag alone.
     */
    boolean validated;
    /**
     * 這條鏈路是否為系統目前的 default network（決定沒指定網路時流量往哪走）。
     * @en This link is the system's default network (where traffic goes when no network is chosen).
     */
    boolean isDefault;
    /**
     * 是否被視為計費網路（影響背景流量政策）。
     * @en Treated as a metered network (affects background data policy).
     */
    boolean metered;
    @nullable String ipv4;          // "192.0.2.20/24" @en IPv4 address with prefix, for example "192.0.2.20/24".
    /** IPv6 位址與前綴。 @en IPv6 address with prefix. */
    @nullable String ipv6;
    /** 預設閘道。 @en Default gateway. */
    @nullable String gateway;
    /** DNS 伺服器。 @en DNS servers. */
    String[] dns;
    /** MTU；不可得時 0。 @en MTU; 0 when not known. */
    int mtu;
    /**
     * WIFI/SOFTAP 才有意義。
     * @en Only meaningful for WIFI and SOFTAP.
     */
    @nullable String ssid;
    /**
     * WIFI 訊號 0-4；不適用時 -1。
     * @en Wi-Fi signal level 0-4; -1 when not applicable.
     */
    int signalLevel;
    /**
     * CELLULAR 才有意義："LTE" / "NR" / "" 。
     * @en Only meaningful for CELLULAR: "LTE", "NR" or "".
     */
    @nullable String radioTech;
}
