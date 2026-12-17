// Kahlali 客戶 API — 裝置管理的動作結果（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.device;

/** 動作的結果。 @en Result of an action. */
parcelable ApplyResult {
    /** ICelDevice.STATUS_*。 @en ICelDevice.STATUS_*. */
    int status;
    /** 原因碼，ICelDevice.REASON_*；成功時為 null。 @en Reason code, ICelDevice.REASON_*; null on success. */
    @nullable String reason;
    /** 給人看的英文說明，內容可能改變，不要拿來判斷。 @en Explanation for people, in English. It may change; do not branch on it. */
    @nullable String detail;
    /** 多久之後再試才有機會通過（毫秒）；0 表示不適用或不知道。 @en How long until a retry can succeed, in milliseconds; 0 when not applicable or unknown. */
    long retryAfterMs;
}
