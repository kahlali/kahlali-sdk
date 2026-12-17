// Lali 客戶 API — 自癒階梯級別（草案 v1，2026-09-04）
//
// ★ 邏輯命名：對外是「做到哪一級」，不是平台內部的 rung 編號或 prop 名稱。
package com.coreedgelab.cel.net;

/** 連線自癒階梯的級別（邏輯命名：對外是「做到哪一級」）。 @en Step of the connection self-healing ladder, by logical name (how far the platform has gone). */
@Backing(type="int")
enum RecoveryRung {
    NONE            = 0,   // 連線正常，階梯歸零 @en Connection is fine; the ladder is reset.
    TUNNEL_REASSERT = 1,   // 最輕：重新宣告管理通道 @en Lightest step: re-assert the maintenance tunnel.
    /** 重啟維運通道。 @en Restart the maintenance tunnel. */
    TUNNEL_RESTART  = 2,
    NET_REASSERT    = 3,   // 保守的網路重新套用（不動 modem） @en Conservative re-apply of network settings (modem untouched).
    RADIO_CYCLE     = 4,   // modem radio 關再開 @en Modem radio off and on.
    SIM_CYCLE       = 5,   // SIM 斷電再上電 @en SIM power off and on.
    MODEM_REBOOT    = 6,   // modem 重開 @en Modem restart.
    DEVICE_REBOOT   = 7,   // 整機重開 @en Device restart.
    STUCK           = 8,   // 階梯用盡仍未恢復 → 停手，等人 @en Ladder exhausted without recovery: the platform stops and waits for a person.
}
