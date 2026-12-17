// Kahlali 客戶 API — 呼叫端自己的狀態（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.device;

/** 呼叫端自己的狀態，只讀。 @en The caller's own state, read-only. */
parcelable SelfState {
    /** ICelDevice.STATUS_APPLIED；不是受管應用程式或簽章不符時為 STATUS_DENIED。 @en ICelDevice.STATUS_APPLIED, or STATUS_DENIED when the caller is not a managed app or its certificate does not match. */
    int status;
    /** status 不是 APPLIED 時的原因碼。 @en Reason code when status is not APPLIED. */
    @nullable String reason;
    /** 是不是受管應用程式。 @en Whether the caller is a managed app. */
    boolean managed;
    /** 角色："fg"（前景，畫面上那一支）、"bg"（背景常駐）或空字串。 @en Role: "fg" (foreground, the one on screen), "bg" (background) or empty. */
    String role = "";
    /** 裝置設定為鎖定模式。 @en The device is set to locked mode. */
    boolean locked;
    /** 畫面現在真的鎖在受管應用程式。 @en The screen is actually locked to the managed app right now. */
    boolean lockTaskActive;
}
