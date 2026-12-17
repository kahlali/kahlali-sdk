// Kahlali 客戶 API — 裝置管理能力（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.device;

/** 這台裝置、這個呼叫端能用的裝置管理功能。用它決定要不要顯示相關按鈕。 @en Device management functions available on this device to this caller. Use it to decide which controls to show. */
parcelable DeviceCapabilities {
    /** ICelDevice.STATUS_APPLIED；呼叫端不能用這個介面時為 STATUS_DENIED。 @en ICelDevice.STATUS_APPLIED, or STATUS_DENIED when the caller may not use this interface. */
    int status;
    /** status 不是 APPLIED 時的原因碼。 @en Reason code when status is not APPLIED. */
    @nullable String reason;
    /** 可以重新開機（次數與時間限制另計）。 @en The device can be restarted (rate limits still apply). */
    boolean canReboot;
    /** 有序號可讀。 @en A serial number is available. */
    boolean canReadSerial;
    /** 有行動網路硬體（讀 IMEI 另外要 READ_PHONE_STATE）。 @en Cellular hardware is present (reading the IMEI also needs READ_PHONE_STATE). */
    boolean canReadImei;
    /** 可以讀 Wi-Fi 出廠 MAC。 @en The factory Wi-Fi MAC can be read. */
    boolean canReadWifiMac;
    /** 這台裝置可以設定時鐘。 @en The clock can be set on this device. */
    boolean canSetTime;
    /** 這台裝置可以設定時區。 @en The time zone can be set on this device. */
    boolean canSetTimeZone;
    /** 這台裝置可以切換自動校時。 @en Automatic time can be switched on this device. */
    boolean canSetAutoTime;
    /** 呼叫端有沒有改時間的授權（API 允許清單＋憑證指紋）。 @en Whether the caller is authorised to change the time (API allowlist entry with a certificate fingerprint). */
    boolean isTimeAuthorized;
    /** 有功能因為裝置的設定方式而不能用時的原因碼（not_device_owner 或 managed_by_host）；沒有就 null。 @en Reason code when some functions are missing because of how the device is set up (not_device_owner or managed_by_host); otherwise null. */
    @nullable String limitedBy;
}
