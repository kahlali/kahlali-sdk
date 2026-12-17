// Lali 客戶 API — 由 NetTypes.aidl 拆出（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.net;

import com.coreedgelab.cel.net.WifiSecurity;

/**
 * 連線到指定 Wi-Fi 站台（設定 + 動作合一：傳進來就是「連這個」）。
 * @en Join a Wi-Fi network (settings and action in one: passing it means "connect to this").
 */
parcelable WifiStationConfig {
    /** 網路名稱。 @en Network name. */
    String ssid;
    /**
     * OPEN 時可為 null。寫入用；讀回一律不回傳。
     * @en May be null for OPEN. Write-only; never returned.
     */
    @nullable String passphrase;
    /**
     * 目標安全型態。UNKNOWN 由平台依掃描結果決定（建議）。第 1 版不支援 EAP，傳 EAP 會回 STATUS_UNSUPPORTED。
     * @en Target security type. UNKNOWN lets the platform decide from scan results (recommended). EAP is not supported in version 1 and returns STATUS_UNSUPPORTED.
     */
    WifiSecurity security;
    /**
     * 隱藏 SSID（不廣播 beacon）的站台，需明講否則掃不到。
     * @en The network does not broadcast its SSID; say so or it will not be found.
     */
    boolean hidden;
    /**
     * 連上後是否設為開機自動連（存進保存清單）。預設 true。
     * @en Save it so the device reconnects at boot. Default true.
     */
    boolean persist;
}
