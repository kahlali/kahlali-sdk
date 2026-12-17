// Lali 客戶 API — 由 NetTypes.aidl 拆出（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.net;

import com.coreedgelab.cel.net.LinkStatus;
import com.coreedgelab.cel.net.LinkType;

/**
 * 整機網路狀態快照。
 * @en Snapshot of the device's network state.
 */
parcelable NetStatus {
    /**
     * 目前 default network 的角色；沒有任何 default 時為 UNKNOWN。
     * @en Role of the current default network; UNKNOWN when there is none.
     */
    LinkType defaultLink;
    /**
     * 每條存在的鏈路一筆，含未連線者（present=false 的完全不列）。
     * @en One entry per link that exists, connected or not (links with present=false are not listed).
     */
    LinkStatus[] links;
    /**
     * 快照時間（SystemClock.elapsedRealtime 基準，僅供比對新舊）。
     * @en Snapshot time (SystemClock.elapsedRealtime base); only for comparing snapshots.
     */
    long timestampMs;
}
