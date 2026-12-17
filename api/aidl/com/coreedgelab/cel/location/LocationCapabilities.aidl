// Lali 客戶 API — 由 LocTypes.aidl 拆出（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.location;

/**
 * 這台裝置實際有哪些定位能力。★ 決定 UI 要不要出現依賴網路定位的選項，用這個。
 * @en Location capabilities of this device. Use it to decide whether location features appear in your UI.
 */
parcelable LocationCapabilities {
    /**
     * GNSS（GPS_PROVIDER），來自 vendor HAL。設備有 GNSS 硬體與 HAL 時為 true；容器版為 false。
     * @en GNSS (GPS_PROVIDER), from the vendor HAL. true when the device has GNSS hardware and a HAL; false in the container edition.
     */
    boolean hasGnss;
    /**
     * FUSED_PROVIDER（AOSP 內建；沒有 Google 服務也有）。
     * @en FUSED_PROVIDER (part of AOSP; available without Google services).
     */
    boolean hasFused;
    /**
     * NETWORK_PROVIDER（以 Wi-Fi／基地台推算）。AOSP 本身沒有實作，所以沒有網路定位服務的映像上為 false：只有 GNSS，收不到 GNSS 訊號的地方（例如室內）沒有位置。
     * @en NETWORK_PROVIDER (Wi-Fi / cell based). AOSP has no implementation of its own, so this is false on images without one: GNSS only, and where no GNSS signal is received (for example indoors) there is no position.
     */
    boolean hasNetworkProvider;
    /**
     * 網路定位的來源，讓你能顯示為什麼沒有："gms" 或 "none"。
     * @en Where network location comes from, so you can show why it is missing: "gms" or "none".
     */
    String networkProviderSource;
    /**
     * 平台能否代你切換定位總開關（應用程式不行；Device Owner 可以用 DevicePolicyManager.setLocationEnabled）。
     * @en Whether the platform can switch the location master switch for you (apps cannot; a Device Owner can, with DevicePolicyManager.setLocationEnabled).
     */
    boolean canControlMasterSwitch;
}
