// Lali 客戶 API — 由 NetTypes.aidl 拆出（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.net;

/**
 * SoftAP（本機當 Wi-Fi 熱點）設定。
 * @en Settings for this device as a Wi-Fi access point.
 */
parcelable SoftApConfig {
    /** 熱點開關。 @en Access point on or off. */
    boolean enabled;
    /** 熱點名稱。 @en Network name. */
    String ssid;
    /**
     * 寫入用；讀回時平台可能以空字串遮蔽（依角色權限）。
     * @en For writing. On read the platform may return an empty string (depends on the caller).
     */
    @nullable String passphrase;
    /**
     * "open" | "wpa2" | "wpa2wpa3"；以 getCapabilities().supportedApSecurity 為準。
     * @en "open", "wpa2" or "wpa2wpa3"; the authoritative list is getCapabilities().supportedApSecurity.
     */
    String security;
    /**
     * 開機自動啟動。
     * @en Start automatically at boot.
     */
    boolean autoStart;
    /**
     * 是否把上行網路分享給連進來的裝置（= tethering）。
     * @en Share the uplink with connected clients (tethering).
     */
    boolean shareUplink;
}
