// Kahlali 客戶 API — 裝置識別碼的讀取結果（stable AIDL：一個檔一個型別）
package com.coreedgelab.cel.device;

/** 一個識別碼。平台不會把值寫進紀錄；你的應用程式也請不要寫。 @en One identifier. The platform never writes the value to its logs; please do not log it either. */
parcelable IdResult {
    /** ICelDevice.STATUS_*；讀到時為 STATUS_APPLIED。 @en ICelDevice.STATUS_*; STATUS_APPLIED when the value was read. */
    int status;
    /** 原因碼，ICelDevice.REASON_*；成功時為 null。 @en Reason code, ICelDevice.REASON_*; null on success. */
    @nullable String reason;
    /** 給人看的英文說明，不要拿來判斷。 @en Explanation for people, in English. Do not branch on it. */
    @nullable String detail;
    /** 值；沒讀到時為 null。 @en The value; null when it was not read. */
    @nullable String value;
    /** 值的來源："hardware" 或 "install_id"（容器版的序號）；沒讀到時為 null。 @en Where the value comes from: "hardware", or "install_id" (the container edition's serial); null when it was not read. */
    @nullable String source;
}
