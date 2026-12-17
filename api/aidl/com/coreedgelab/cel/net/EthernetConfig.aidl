// Lali 客戶 API — 由 NetTypes.aidl 拆出（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.net;

/**
 * 乙太網路設定。
 * @en Ethernet settings.
 */
parcelable EthernetConfig {
    /**
     * "uplink"：一般上行（DHCP、具 INTERNET 能力，插上就可能成為預設網路）。"local"：本地網段（相機 LAN、直連設備），刻意不具 INTERNET 能力，所以永遠不會成為預設網路、也不會有預設路由。兩者互斥：要插上網路線就自動改走乙太網路，請用 uplink。
     * @en "uplink": a normal uplink (DHCP, has INTERNET, may become the default network when plugged in). "local": a local segment (camera LAN, directly attached equipment) that deliberately has no INTERNET capability, so it never becomes the default network and never gets a default route. The two are exclusive: to switch to Ethernet automatically when a cable is plugged in, use uplink.
     */
    String role;
    /**
     * "dhcp" 或 CIDR（"192.168.100.1/24"）。role=local 時才會用到 static。
     * @en "dhcp" or a CIDR address such as "192.168.100.1/24". A static address is only used with role=local.
     */
    String address;
    @nullable String gateway;       // 空＝不產生 default route @en Gateway; empty means no default route.
    /** DNS 伺服器。 @en DNS servers. */
    String[] dns;
}
