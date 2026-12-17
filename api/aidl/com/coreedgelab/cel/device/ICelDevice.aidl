// Kahlali 客戶 API — 裝置管理（v1，2026-12-11）
//
// 這裡的功能都是標準 Android 給 Device Owner 的功能（DevicePolicyManager），Kahlali 已經接好：
// 客戶的受管 app 不必自己當 Device Owner，也不必拿平台權限。
//
// 誰能用：只有 CelShell 的受管 app（managed app），而且簽章要對得上（Binder uid → 套件 → 憑證）。
//   API 允許清單裡、但不是受管 app 的程式不能用這個介面（ICelNetwork 等其他介面不同，那些兩種都行）。
//   改時間、時區、自動校時再多一關：套件要在 API 允許清單裡，而且那一筆有寫憑證指紋（pkg:SHA256）。
//
// 契約（與其他介面一致）：所有方法都不丟例外；做不到回 STATUS_UNSUPPORTED＋原因碼；只增不刪。
//   不要自己宣告 VERSION／getInterfaceVersion：stable AIDL 會自動產生，自己寫會編譯失敗。
//
// 取得方式：
//   Intent i = new Intent("com.coreedgelab.cel.device.ICelDevice");
//   i.setPackage("com.coreedgelab.celshell");
package com.coreedgelab.cel.device;

import com.coreedgelab.cel.device.ApplyResult;
import com.coreedgelab.cel.device.DeviceCapabilities;
import com.coreedgelab.cel.device.IdResult;
import com.coreedgelab.cel.device.SelfState;

/** 裝置管理：重新開機、裝置識別碼、時間與時區、自己的受管／鎖定狀態。只給受管應用程式；所有方法都不丟例外。綁定：action com.coreedgelab.cel.device.ICelDevice、套件 com.coreedgelab.celshell。 @en Device management: restart, device identifiers, clock and time zone, and your own managed / locked state. For managed apps only; no method throws. These are functions standard Android gives to a Device Owner; Kahlali has them wired up, so your app does not have to be the Device Owner. Bind with action com.coreedgelab.cel.device.ICelDevice in package com.coreedgelab.celshell. */
interface ICelDevice {
    // status 數值與 ICelNetwork／ICelLocation 相同，方便共用處理。
    /** 已完成，而且讀回相符。 @en Done and read back to match. */
    const int STATUS_APPLIED     = 0;
    /** 已接受，稍後執行（重新開機）。 @en Accepted; it happens shortly (restart). */
    const int STATUS_PENDING     = 1;
    /** 不允許；reason 說明原因。 @en Refused; reason says why. */
    const int STATUS_DENIED      = 2;
    /** 這台裝置做不到；reason 說明原因。 @en Not possible on this device; reason says why. */
    const int STATUS_UNSUPPORTED = 3;
    /** 參數不合法。 @en Invalid parameters. */
    const int STATUS_INVALID     = 4;
    /** 其他失敗。 @en Other failure. */
    const int STATUS_ERROR       = 5;

    // 原因碼：程式判斷用這個（或 status），不要比對 detail。只增不刪；不認得的碼請照 status 處理。
    /** 呼叫端不是受管應用程式。 @en The caller is not a managed app. */
    const String REASON_NOT_MANAGED         = "not_managed";
    /** 呼叫端的簽章跟裝置上記的不同。 @en The caller's certificate differs from the one on record. */
    const String REASON_SIGNATURE_MISMATCH  = "signature_mismatch";
    /** 改時間需要在 API 允許清單裡。 @en Changing the time needs an entry on the API allowlist. */
    const String REASON_NOT_IN_ALLOWLIST    = "not_in_allowlist";
    /** 允許清單裡那一筆沒有憑證指紋。 @en The allowlist entry has no certificate fingerprint. */
    const String REASON_NOT_PINNED          = "not_pinned";
    /** 呼叫端自己沒有需要的 Android 權限。 @en The caller itself lacks the Android permission. */
    const String REASON_PERMISSION_MISSING  = "permission_missing";
    /** 距離上一次由應用程式要求的重新開機還不到一小時。 @en Less than one hour since the last restart requested by an app. */
    const String REASON_REBOOT_TOO_SOON     = "reboot_too_soon";
    /** 開機還不到 10 分鐘。 @en The device started less than 10 minutes ago. */
    const String REASON_RECENTLY_BOOTED     = "recently_booted";
    /** 系統更新進行中。 @en A system update is in progress. */
    const String REASON_UPDATE_IN_PROGRESS  = "update_in_progress";
    /** 裝置本來就要重新開機了（每日排程）。 @en The device is already about to restart (daily schedule). */
    const String REASON_REBOOT_PENDING      = "reboot_pending";
    /** 通話中。 @en A phone call is in progress. */
    const String REASON_CALL_IN_PROGRESS    = "call_in_progress";
    /** 自動校時開著，不能手動改時間。 @en Automatic time is on, so the clock cannot be set by hand. */
    const String REASON_AUTO_TIME_ON        = "auto_time_on";
    /** 自動時區開著，不能手動改時區。 @en Automatic time zone is on, so the zone cannot be set by hand. */
    const String REASON_AUTO_TIME_ZONE_ON   = "auto_time_zone_on";
    /** 時間超出合理範圍。 @en The time is outside the accepted range. */
    const String REASON_TIME_OUT_OF_RANGE   = "time_out_of_range";
    /** 不認得的時區 ID。 @en Unknown time zone ID. */
    const String REASON_BAD_TIME_ZONE       = "bad_time_zone";
    /** 沒有這個 SIM 卡槽。 @en No such SIM slot. */
    const String REASON_BAD_SLOT            = "bad_slot";
    /** CelShell 不是這台裝置的 Device Owner。 @en CelShell is not the Device Owner of this device. */
    const String REASON_NOT_DEVICE_OWNER    = "not_device_owner";
    /** Android 跑在容器裡，這項由主機管理。 @en Android runs in a container and the host manages this. */
    const String REASON_MANAGED_BY_HOST     = "managed_by_host";
    /** 沒有行動網路硬體。 @en No cellular hardware. */
    const String REASON_NO_MODEM            = "no_modem";
    /** 沒有 Wi-Fi 硬體。 @en No Wi-Fi hardware. */
    const String REASON_NO_WIFI             = "no_wifi";
    /** 系統沒有回傳這個值。 @en The system returned no value. */
    const String REASON_NOT_READABLE        = "not_readable";
    /** 平台寫不進保護用的紀錄，所以沒有執行。 @en The platform could not save its safety record, so nothing was done. */
    const String REASON_RECORD_FAILED       = "record_failed";
    /** 送出了，但讀回不符。 @en Sent, but the value read back differs. */
    const String REASON_NOT_APPLIED         = "not_applied";
    /** 平台內部錯誤。 @en Internal platform error. */
    const String REASON_INTERNAL            = "internal";

    /**
     * 這台裝置、這個呼叫端可以用哪些功能。不是受管應用程式時 status 為 DENIED，其他欄位都是 false。
     * @en What this device offers to this caller. For a caller that is not a managed app, status is DENIED and every other field is false.
     */
    DeviceCapabilities getCapabilities();

    /**
     * 自己的狀態：有沒有受管、裝置現在有沒有鎖定。
     * @en Your own state: whether you are managed, and whether the device is locked right now.
     */
    SelfState getSelfState();

    /**
     * 重新開機。接受時回 PENDING，幾秒內重開；請先存好資料再呼叫。整台裝置每小時最多一次（所有應用程式合計），開機 10 分鐘內、系統更新中、通話中都會拒絕。一小時是用裝置自己的計時算的，不看時鐘，改時間沒有用；裝置在那之後重開過的話，要從這次開機起算滿一小時。接受後就算平台沒有真的重開，也算用掉一次。每次要求（包含被拒絕的）都會留在裝置的操作紀錄。
     * @en Restart the device. Returns PENDING when accepted and restarts within seconds, so save your data first. At most once per hour for the whole device (all apps together; the wall clock is not used, so changing the time does not help), and refused during the first 10 minutes after start, during a system update and during a phone call. Only time the device can prove counts: if it has restarted since, one hour must pass from this start. An accepted request counts even if the platform then fails to restart. Every request, refused ones included, is kept in the device's activity log.
     */
    ApplyResult reboot();

    /**
     * 裝置序號。容器版沒有硬體序號，回這份安裝的識別碼（source 為 "install_id"）。
     * @en Device serial number. The container edition has no hardware serial and returns the ID of this installation (source is "install_id").
     */
    IdResult getSerial();

    /**
     * IMEI。slot 從 0 起算。呼叫端自己要有 READ_PHONE_STATE 權限，沒有就回 DENIED／permission_missing。
     * @en IMEI. slot counts from 0. The caller itself must hold READ_PHONE_STATE, otherwise the result is DENIED / permission_missing.
     */
    IdResult getImei(int slot);

    /**
     * Wi-Fi 的出廠 MAC 位址（不是連線時用的隨機位址）。
     * @en Factory Wi-Fi MAC address (not the randomized one used on a network).
     */
    IdResult getWifiMac();

    /**
     * 設定時鐘，Unix 毫秒（UTC）。自動校時開著時拒絕。範圍：系統建置日期（最早 2025-01-01）到 2037-12-31。除了受管，還要在 API 允許清單裡、而且有憑證指紋。
     * @en Set the clock, Unix milliseconds (UTC). Refused while automatic time is on. Range: the system's build date (2025-01-01 at the earliest) to 2037-12-31. Besides being managed, the caller needs an API allowlist entry with a certificate fingerprint.
     */
    ApplyResult setTime(long epochMs);

    /**
     * 設定時區（IANA ID，例如 "Asia/Taipei"，大小寫要一致）。自動時區開著時拒絕。授權同 setTime。
     * @en Set the time zone (IANA ID such as "Asia/Taipei", case-sensitive). Refused while automatic time zone is on. Same authorisation as setTime.
     */
    ApplyResult setTimeZone(String zoneId);

    /**
     * 自動校時開關。授權同 setTime。
     * @en Automatic time on or off. Same authorisation as setTime.
     */
    ApplyResult setAutoTime(boolean enabled);
}
