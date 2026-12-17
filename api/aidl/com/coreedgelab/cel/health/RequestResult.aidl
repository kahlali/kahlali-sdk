// Kahlali 客戶 API — 申請的結果（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.health;

/** 申請成為受管應用程式的結果。 @en Result of asking to become a managed app. */
parcelable RequestResult {
    /** ICelHealth.STATUS_*：APPLIED＝已經是受管應用程式；PENDING＝等管理者核准。 @en ICelHealth.STATUS_*: APPLIED = you are a managed app now; PENDING = waiting for an administrator. */
    int status;
    /** 原因碼，ICelHealth.REASON_*。 @en Reason code, ICelHealth.REASON_*. */
    @nullable String reason;
    /** 給人看的英文說明，內容可能改變，不要拿來判斷。 @en Explanation for people, in English. It may change; do not branch on it. */
    @nullable String detail;
    /** 申請編號；沒有建立申請時為 null。 @en Request ID; null when no request was created. */
    @nullable String requestId;
    /** 申請現在的狀態：ICelHealth.REQ_*。 @en Where the request stands now: ICelHealth.REQ_*. */
    String state = "none";
    /** 多久之後再試才有機會通過（毫秒）；0 表示不適用。 @en How long until a retry can succeed, in milliseconds; 0 when it does not apply. */
    long retryAfterMs;
    /** 等待中的申請什麼時候逾時（Unix 毫秒）；0 表示不適用。 @en When a waiting request expires (Unix milliseconds); 0 when it does not apply. */
    long expiresAtMs;
}
