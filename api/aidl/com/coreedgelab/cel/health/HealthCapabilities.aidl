// Kahlali 客戶 API — ICelHealth 的能力（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.health;

/** 這台裝置、這個呼叫端能用的 ICelHealth 功能。 @en ICelHealth functions available on this device to this caller. */
parcelable HealthCapabilities {
    /** ICelHealth.STATUS_APPLIED；呼叫端不能用時為其他值。 @en ICelHealth.STATUS_APPLIED, or another status when the caller cannot use it. */
    int status;
    /** status 不是 APPLIED 時的原因碼。 @en Reason code when status is not APPLIED. */
    @nullable String reason;
    /** 可以讀自己的狀態。 @en Your own state can be read. */
    boolean canReadSelf;
    /** 可以申請成為受管應用程式（已經受管時為 false）。 @en You can ask to become a managed app (false when you already are one). */
    boolean canRequestManaged;
    /** canRequestManaged 為 false 時的原因碼；沒有就 null。 @en Reason code when canRequestManaged is false; otherwise null. */
    @nullable String requestLimitedBy;
    /** 現在申請會不會自動核准（在 API 允許清單裡、簽章相符）。 @en Whether a request now would be approved automatically (on the API allowlist with a matching certificate). */
    boolean wouldAutoApprove;
}
