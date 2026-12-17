// Lali 客戶 API — SIM 卡狀態（對應 TelephonyManager.SIM_STATE_*，但用邏輯命名）
package com.coreedgelab.cel.net;

/** SIM 卡狀態（對應 TelephonyManager.SIM_STATE_*，邏輯命名）。 @en SIM card state (maps TelephonyManager.SIM_STATE_* to logical names). */
@Backing(type="int")
enum SimState {
    /** 未知。 @en Unknown. */
    UNKNOWN        = 0,
    ABSENT         = 1,   // 沒插卡 @en No card inserted.
    /** 需要 PIN。 @en PIN required. */
    PIN_REQUIRED   = 2,
    /** 需要 PUK。 @en PUK required. */
    PUK_REQUIRED   = 3,
    /** 網路鎖。 @en Network locked. */
    NETWORK_LOCKED = 4,
    /** 就緒。 @en Ready. */
    READY          = 5,
    NOT_READY      = 6,   // 卡在，但還沒初始化完（開機時可能出現） @en Card present but not initialised yet (can happen at boot).
    /** 永久停用。 @en Permanently disabled. */
    PERM_DISABLED  = 7,
    CARD_IO_ERROR  = 8,   // 讀卡失敗——可能原因包括卡座接觸不良或震動 @en Card read error; possible causes include poor contact or vibration.
    /** 卡片受限。 @en Card restricted. */
    CARD_RESTRICTED= 9,
}
