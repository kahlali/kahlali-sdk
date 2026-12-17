// Kahlali 客戶 API — 呼叫端自己的狀態（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.health;

/** 呼叫端自己的狀態，只讀。裝置與監督的欄位只在受管時填，非受管時一律是 false／0。 @en The caller's own state, read-only. Device and supervisor fields are filled only for a managed app; otherwise they are false / 0. */
parcelable SelfStatus {
    /** ICelHealth.STATUS_APPLIED；讀不到時為其他值。 @en ICelHealth.STATUS_APPLIED, or another status when it cannot be read. */
    int status;
    /** status 不是 APPLIED 時的原因碼。 @en Reason code when status is not APPLIED. */
    @nullable String reason;
    /** 平台認定的呼叫端套件名。 @en The caller's package name as the platform sees it. */
    String packageName = "";
    /** 是不是受管應用程式。 @en Whether the caller is a managed app. */
    boolean managed;
    /** 角色："fg"（前景）、"bg"（背景）或空字串。 @en Role: "fg" (foreground), "bg" (background) or empty. */
    String role = "";
    /** 裝置設定為鎖定模式（只在受管時填）。 @en The device is set to locked mode (managed apps only). */
    boolean locked;
    /** 畫面現在真的鎖在受管應用程式（只在受管時填）。 @en The screen is actually locked to the managed app right now (managed apps only). */
    boolean lockTaskActive;
    /** 監督者正在看著它，結束時會自動重新啟動。 @en The supervisor is watching it and restarts it when it stops. */
    boolean supervised;
    /** 管理者把它停了，不會自動重新啟動。 @en An administrator stopped it; it is not restarted automatically. */
    boolean stopped;
    /** 連續結束太多次，暫停重新啟動中。 @en It stopped too many times in a row; restarts are paused for now. */
    boolean coolingDown;
    /** 已經停止自動重新啟動，要管理者處理。 @en Automatic restarts have stopped; an administrator needs to look at it. */
    boolean gaveUp;
    /** 連續被重新啟動的次數。 @en How many times in a row it has been restarted. */
    int relaunchCount;
    /** 自己的申請：ICelHealth.REQ_*。 @en Your request: ICelHealth.REQ_*. */
    String request = "none";
    /** 申請編號；沒有申請時為 null。 @en Request ID; null when there is none. */
    @nullable String requestId;
    /** 申請的角色："fg"、"bg" 或空字串。 @en Role asked for: "fg", "bg" or empty. */
    String requestRole = "";
    /** 申請最後一次變化的時間（Unix 毫秒）；0 表示沒有。 @en When the request last changed (Unix milliseconds); 0 when there is none. */
    long requestUpdatedAtMs;
    /** request 為 failed 或 denied 時的原因碼。 @en Reason code when request is failed or denied. */
    @nullable String requestReason;
    /** 多久之後可以再申請（毫秒）；0 表示現在就可以或不適用。 @en How long until you may ask again, in milliseconds; 0 when you may ask now or it does not apply. */
    long retryAfterMs;
}
