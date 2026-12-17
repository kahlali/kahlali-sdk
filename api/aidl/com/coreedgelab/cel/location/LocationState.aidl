// Lali 客戶 API — 由 LocTypes.aidl 拆出（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.location;

/**
 * 定位當下狀態。皆為讀回值。
 * @en Current location state. All values are read back.
 */
parcelable LocationState {
    /**
     * 系統定位總開關（Settings.Secure LOCATION_MODE）。關掉時所有 provider 都不給座標。
     * @en System location master switch. When off, no provider gives positions.
     */
    boolean masterSwitchOn;
    /** GNSS provider 是否啟用。 @en GNSS provider enabled. */
    boolean gnssEnabled;
    /** 網路定位 provider 是否啟用。 @en Network location provider enabled. */
    boolean networkEnabled;
    /**
     * 有安裝網路定位服務時，它的精準度開關；沒有時恆為 false。
     * @en Accuracy switch of the network location provider when one is installed; always false without one.
     */
    boolean gmsAccuracySwitchOn;
    /**
     * 目前可見 / 實際用於定位的衛星數；不可得時 -1。
     * @en Satellites visible / used for the fix (see satellitesUsed); -1 when not available.
     */
    int satellitesVisible;
    /** 定位實際使用的衛星數；不可得時 -1。 @en Satellites used for the fix; -1 when not available. */
    int satellitesUsed;
    /**
     * 距最後一次 fix 的毫秒數；從未定位過為 -1。
     * @en Milliseconds since the last fix; -1 if there has never been one.
     */
    long lastFixAgeMs;
    /**
     * 最後一次 fix 的來源："gps" | "fused" | "network" | ""。
     * @en Source of the last fix: "gps", "fused", "network" or "".
     */
    String lastFixSource;
}
