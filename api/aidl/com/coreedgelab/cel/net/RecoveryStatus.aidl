// Lali 客戶 API — 連線自癒狀態（草案 v1，2026-09-04）
//
// ★ 為什麼這個要給客戶看：
//   客戶 app 連不到自己的伺服器時，可以先問平台：是 app 的問題還是網路的問題。
//   平台其實**已經知道**答案（它正在跑自癒階梯），但那個知識完全鎖在平台側，
//   客戶只能看到一個沒有解釋的 timeout。把它露出來，現場的判斷成本會差很多：
//     rung=NONE            → 網路好好的，problem is yours
//     rung=RADIO_CYCLE     → 平台正在重置 modem，等它跑完（會斷數十秒，這是預期行為）
//     rung=STUCK           → 自癒用盡，需要人到現場
//
// ⛔ 這是**唯讀**的。客戶 app 不能觸發任何一級 —— 那些動作會讓連線中斷數十秒
//    （含我方維運隧道），屬平台自癒與維運介面的職權。理由見主文件 §9.10。
//
// ⛔ 不揭露 hub 位址、隧道端點或任何我方管理平面的細節，只講「對外連線」這件事。
package com.coreedgelab.cel.net;

import com.coreedgelab.cel.net.RecoveryRung;

/** 連線自癒狀態（唯讀）。回答「連不到伺服器，是我壞了還是網路壞了」。 @en Connection self-healing status (read-only). Answers "I cannot reach my server: is it me or the network?": rung NONE means the network is fine; RADIO_CYCLE means the platform is resetting the modem (expect tens of seconds offline); STUCK means someone has to go to the device. Apps cannot trigger any step. */
parcelable RecoveryStatus {
    /**
     * 平台目前判定的連線健康狀態。false 代表自癒階梯正在運作。
     * @en The platform's verdict on connection health. false means the self-healing ladder is running.
     */
    boolean healthy;
    /**
     * 目前已升到哪一級。healthy=true 時為 NONE。
     * @en Highest step reached so far; NONE when healthy.
     */
    RecoveryRung rung;
    /**
     * 對外連線中斷了多久（毫秒）；未中斷為 -1。
     * @en How long the outside connection has been down, in milliseconds; -1 if it is not down.
     */
    long outageMs;
    /**
     * 上一次實際執行的自癒動作；從未執行為 NONE。
     * @en Last self-healing action actually taken; NONE if never.
     */
    RecoveryRung lastAction;
    /**
     * 距上一次自癒動作的毫秒數；從未執行為 -1。
     * @en Milliseconds since the last self-healing action; -1 if never.
     */
    long lastActionAgeMs;
    /**
     * 階梯已用盡仍未恢復；平台已停手等人處理。請顯示「需要現場處理」，不要繼續重試。
     * @en Ladder exhausted without recovery; the platform has stopped and waits for a person. Show "needs on-site service" instead of retrying.
     */
    boolean stuck;
    /**
     * 自癒過程已用掉的整機重開次數 / 上限（防迴圈）。
     * @en Device restarts used by self-healing so far (loop protection), see rebootsMax.
     */
    int rebootsUsed;
    /** 自癒可用的整機重開上限。 @en Maximum number of device restarts self-healing may use. */
    int rebootsMax;
}
