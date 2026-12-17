// Lali 客戶 API — 由 NetTypes.aidl 拆出（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.net;

/**
 * 每一個 setter 的結果。
 * @en Result of every write call (setter).
 */
parcelable ApplyResult {
    /**
     * ICelNetwork.STATUS_* 其中之一。APPLIED：已寫入並讀回，讀回值相符。PENDING：已接受但尚未收斂（例如 SIM 尚未就緒、介面尚未 up）；平台會持續重試，結果以 ICelNetworkCallback.onConfigSettled 回報。PENDING 不是失敗。DENIED：呼叫端不在 API 允許清單。UNSUPPORTED：這台設備或版本沒有這個能力（先問 getCapabilities()）；容器版的網路寫入一律回 UNSUPPORTED，detail 以 "managed_by_host" 開頭。INVALID：參數不合法。ERROR：其他失敗，見 detail。
     * @en One of the ICelNetwork.STATUS_* values. APPLIED: written and read back, and the read-back matches. PENDING: accepted but not settled yet (for example the SIM is not ready or the interface is not up); the platform keeps retrying and reports the outcome with ICelNetworkCallback.onConfigSettled. PENDING is not a failure. DENIED: the caller is not on the API allowlist. UNSUPPORTED: this device or edition does not have the capability (ask getCapabilities() first); in the container edition every network write returns UNSUPPORTED with a detail that starts with "managed_by_host". INVALID: invalid parameters. ERROR: any other failure; see detail.
     */
    int status;
    /** 補充說明，給人看；只有開頭的 managed_by_host 可以拿來判斷。 @en Human-readable detail. Only the documented prefix "managed_by_host" is meant for code; do not branch on the rest of the text. */
    @nullable String detail;
}
