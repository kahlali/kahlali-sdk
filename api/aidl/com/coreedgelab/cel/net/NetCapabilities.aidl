// Lali 客戶 API — 由 NetTypes.aidl 拆出（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.net;

/**
 * 這塊板子/這版 image 實際支援哪些能力。全部由平台回答，不要用機型字串猜。
 * @en What this device and image actually support. Always ask the platform; do not guess from the model name.
 */
parcelable NetCapabilities {
    int apiVersion;                 // = ICelNetwork.VERSION @en = ICelNetwork.VERSION (the interface version the platform implements).
    /** 有乙太網路。 @en Has Ethernet. */
    boolean hasEthernet;
    /** 可以當 Wi-Fi station 連別人的 AP。 @en Can join Wi-Fi networks as a station. */
    boolean hasWifiStation;
    /** 可以當熱點。 @en Can be a Wi-Fi access point. */
    boolean hasSoftAp;
    /** 有行動網路。 @en Has cellular. */
    boolean hasCellular;
    /** 可以分享網路。 @en Can share its uplink (tethering). */
    boolean hasTethering;
    /**
     * 可設定的行動網路偏好字串（見 MobileConfig.preference）。
     * @en Mobile preference names you can set (see MobileConfig.preference).
     */
    String[] supportedMobilePrefs;
    /**
     * 可設定的 SoftAP 安全型態（見 SoftApConfig.security）。
     * @en Access point security types you can set (see SoftApConfig.security).
     */
    String[] supportedApSecurity;
}
