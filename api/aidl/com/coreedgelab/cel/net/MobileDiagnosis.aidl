// Lali 客戶 API — 行動網路診斷聚合（草案 v1，2026-09-04）
//
// ★ 這支存在的理由要說清楚，否則它會變成「重新包裝標準 API」的壞例子：
//
//   SIM 清單、SIM 狀態、鄰近基地台、訊號強度——**客戶 app 自己就拿得到**
//   （`getActiveSubscriptionInfoList()` 只要 READ_PHONE_STATE、
//     `getSimState()` 免權限、`getAllCellInfo()` 只要 ACCESS_FINE_LOCATION）。
//   那些**不該**由我們代讀。
//
//   這裡只放兩類客戶拿不到的東西：
//     ① **平台政策的期望值 vs 實際值** —— RAT 政策是我方 CelShell 在執行期冪等強制的，
//        期望值只存在平台這一側；客戶看得到 live RAT，卻無從得知「這是不是我們要的」。
//     ② **只有特權才讀得到、或需要跨多個 service 才拼得出來的判斷** ——
//        例如 default data sub 有沒有被指派（GSI 上不會自動指派，沒指派就永遠沒有行動網路，
//        但表面症狀是「SIM 正常、註冊成功、就是不通」）。
//
//   ⛔ 這支不回傳 ICCID / IMSI / IMEI。那些是識別碼、鎖在 READ_PRIVILEGED_PHONE_STATE 後面，
//      平台代讀再轉發＝幫呼叫端繞過閘門（與 Wi-Fi BSSID、定位座標同一條紅線）。
package com.coreedgelab.cel.net;

import com.coreedgelab.cel.net.SimState;

/** 行動網路「為什麼不通」的一次性判讀（只放客戶應用程式自己拿不到的東西）。 @en One-shot answer to "why is cellular not working". Contains only what an app cannot read itself: the platform's intended policy versus the live value, and conclusions that need several system services. It never returns ICCID, IMSI or IMEI. */
parcelable MobileDiagnosis {
    /**
     * 行動數據目前是否真的可用（有 PDN、有 IP）。
     * @en Mobile data is actually usable (has a PDN and an IP address).
     */
    boolean dataConnected;

    /**
     * 實際使用的無線技術："LTE"、"NR"、"UMTS" 或 ""。
     * @en Live radio technology: "LTE", "NR", "UMTS" or "".
     */
    String ratLive;
    /**
     * 平台期望的無線技術政策（邏輯名，例如 "lte" 或 "lte_nr"）。
     * @en The radio technology policy the platform intends (logical name such as "lte" or "lte_nr").
     */
    String ratPolicy;
    /**
     * 期望的政策是否已套到 modem（以讀回確認）。false 代表尚未生效；開機時可能發生：SIM 就緒前套用的設定會被靜默丟掉。
     * @en Whether the intended policy has been applied to the modem (checked by read-back). false means it has not taken effect yet; this can happen at boot, when settings applied before the SIM is ready are silently dropped.
     */
    boolean ratPolicyEnforced;

    /**
     * 是否已指派預設數據 SIM。沒有的話，SIM 讀得到、也註冊上了，但永遠不會建立數據連線。
     * @en Whether a default data SIM is assigned. Without it the SIM is readable and registered but no data connection is ever set up.
     */
    boolean defaultDataSubAssigned;

    /**
     * modem radio 是否開啟（飛航模式/平台自癒關閉時為 false）。
     * @en Modem radio power is on (false in airplane mode or while the platform power-cycles it).
     */
    boolean radioPowerOn;

    /** SIM 卡狀態。 @en SIM card state. */
    SimState simState;
    /**
     * 電信商顯示名稱與 PLMN（"46689"）。空字串＝尚未註冊。
     * @en Operator display name. Empty means not registered.
     */
    String operatorName;
    /** PLMN（例 "46689"）；空字串＝尚未註冊。 @en PLMN (for example "46689"). Empty means not registered. */
    String operatorNumeric;
    /**
     * 訊號格數 0-4；不可得為 -1。
     * @en Signal level 0-4; -1 when not available.
     */
    int signalLevel;

    /**
     * 平台對「為什麼不通」的判讀，給人看（不要拿來做程式分支）：例如 "ok"、"no_sim"、"sim_not_ready"、"no_default_data_sub"、"not_registered"、"rat_policy_not_enforced"、"radio_off"、"unknown"。
     * @en The platform's reading of why it does not work, for people (do not branch on it): for example "ok", "no_sim", "sim_not_ready", "no_default_data_sub", "not_registered", "rat_policy_not_enforced", "radio_off", "unknown".
     */
    String reason;

    /**
     * 距平台上一次執行行動網路自癒的毫秒數；從未執行為 -1。
     * @en Milliseconds since the platform last ran cellular self-healing; -1 if never.
     */
    long lastRecoveryAgeMs;
}
