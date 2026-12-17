// Lali 客戶 API — 由 NetTypes.aidl 拆出（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.net;

/**
 * 行動網路設定。
 * @en Cellular settings.
 */
parcelable MobileConfig {
    /** 行動數據開關。 @en Mobile data on or off. */
    boolean dataEnabled;
    /** 漫遊開關。 @en Data roaming on or off. */
    boolean roamingEnabled;
    /**
     * 無線接取技術偏好的邏輯名："lte"、"lte_nr"、"lte_3g_2g"、"auto" 等；以 getCapabilities().supportedMobilePrefs 為準。不要傳 Android 的 network mode 數字。在無人值守設備上，含 2G/3G 的寬鬆設定在我們的測試中造成 LTE 反覆斷線。
     * @en Radio access technology preference by logical name: "lte", "lte_nr", "lte_3g_2g", "auto" and others; the authoritative list is getCapabilities().supportedMobilePrefs. Do not pass Android network-mode numbers. On unattended devices, permissive settings that include 2G/3G have caused repeated LTE drops in our tests.
     */
    String preference;
    @nullable String apn;           // null＝不動 APN @en APN; null leaves the APN unchanged.
}
