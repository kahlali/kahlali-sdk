// Kahlali 客戶 API — 申請成為受管應用程式的內容（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.health;

/** 申請的內容。 @en What you ask for. */
parcelable ManagedRequest {
    /** 想要的角色：ICelHealth.ROLE_BACKGROUND（"bg"，預設）或 ROLE_FOREGROUND（"fg"）。 @en Role you ask for: ICelHealth.ROLE_BACKGROUND ("bg", the default) or ROLE_FOREGROUND ("fg"). */
    String role = "bg";
    /** 給管理者看的一句說明，最多 100 個字元；可以留空。主控台會標示這是應用程式自己寫的。 @en One line for the administrator, at most 100 characters; may be empty. The console marks it as written by the app. */
    String note = "";
}
