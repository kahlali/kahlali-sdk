// Lali 客戶 API — 網路事件回呼（草案 v1）
package com.coreedgelab.cel.net;

import com.coreedgelab.cel.net.LinkStatus;
import com.coreedgelab.cel.net.LinkType;
import com.coreedgelab.cel.net.NetStatus;
import com.coreedgelab.cel.net.RecoveryStatus;
import com.coreedgelab.cel.net.WifiScanEntry;
import com.coreedgelab.cel.net.WifiState;

/** 網路事件回呼。用 ICelNetwork.registerCallback 註冊；全部是 oneway。 @en Network event callback. Register it with ICelNetwork.registerCallback. All methods are oneway. Your Stub must also override getInterfaceVersion() and getInterfaceHash(). */
oneway interface ICelNetworkCallback {
    /**
     * 預設網路換了（例如插上網路線，ETHERNET 取代 CELLULAR）。這只是通知：既有 socket 不會搬過去；需要跟著換網的長連線請自己重建。
     * @en The default network changed (for example a cable was plugged in and ETHERNET replaced CELLULAR). This is a notification: existing sockets do not move; re-create long-lived connections yourself if they should follow.
     */
    void onDefaultLinkChanged(LinkType previous, LinkType current);

    /**
     * 任一鏈路狀態改變（up/down、取得 IP、validated 變化）。
     * @en Any link changed (up/down, got an address, validated changed).
     */
    void onLinkChanged(in LinkStatus link);

    /**
     * 先前回 PENDING 的設定已收斂（或最終失敗）。kind："ethernet"、"softap"、"wifi"、"mobile" 或 "tethering"。
     * @en A setting that returned PENDING has settled (or finally failed). kind: "ethernet", "softap", "wifi", "mobile" or "tethering".
     */
    void onConfigSettled(String kind, boolean success, @nullable String detail);

    /**
     * 整機快照（註冊當下平台會先送一次，之後只在有變化時送）。
     * @en Device snapshot. Sent once right after you register, then only on change.
     */
    void onStatus(in NetStatus status);

    /**
     * 掃描結果（startWifiScan() 之後，或系統自己掃描時）。用 timestampMs 分辨新舊。BSSID 是否填入依呼叫端的定位權限而定，見 getLastScanResults()。
     * @en Scan results (after startWifiScan(), or when the system scans by itself). timestampMs tells new from old. BSSID depends on the caller's location permission, see getLastScanResults().
     */
    void onWifiScanResults(in WifiScanEntry[] results, long timestampMs);

    /**
     * Wi-Fi station 狀態改變（進度、成功、失敗）。失敗時 state.failure 會指出是不是密碼錯：這是 connectWifi() 唯一可靠的結果。
     * @en Wi-Fi station state changed (progress, success, failure). On failure state.failure tells whether it was the password: this is the only reliable result of connectWifi().
     */
    void onWifiStateChanged(in WifiState state);

    /**
     * 自癒狀態改變（開始、升到下一級、恢復、卡死）。用它來暫停你自己的重試，並顯示現場人員需要知道的事。
     * @en Self-healing state changed (started, moved to the next step, recovered, stuck). Use it to pause your own retries and to show what the field team needs to know.
     */
    void onRecoveryStateChanged(in RecoveryStatus status);
}
