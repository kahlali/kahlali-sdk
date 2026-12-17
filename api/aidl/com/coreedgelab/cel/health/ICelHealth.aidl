// Kahlali 客戶 API — 應用程式自己的狀態（v1，2026-12-14；ICelHealth 第一步）
//
// 誰能用：任何應用程式。身分由系統認定（Binder 呼叫端 uid → 套件），不收套件名參數，所以只能問自己、讀不到別人的。
//   非受管的應用程式也能用：問「我受管了嗎」「我的申請到哪了」，或申請成為受管應用程式。
//
// 申請成為受管（requestManaged）只建立「申請」：
//   在 API 允許清單裡、那一筆寫成「套件:SHA-256」而且簽章相符 → 自動核准；
//   否則等管理者在主控台核准或拒絕，24 小時沒處理就逾時。鎖定與解除鎖定不在這個介面裡，申請也不會改鎖定狀態。
//
// 契約（與其他介面一致）：所有方法都不丟例外；做不到回 STATUS_UNSUPPORTED＋原因碼；只增不刪。
//   不要自己宣告 VERSION／getInterfaceVersion：stable AIDL 會自動產生，自己寫會編譯失敗。
//
// 取得方式：
//   Intent i = new Intent("com.coreedgelab.cel.health.ICelHealth");
//   i.setPackage("com.coreedgelab.celshell");
package com.coreedgelab.cel.health;

import com.coreedgelab.cel.health.HealthCapabilities;
import com.coreedgelab.cel.health.ManagedRequest;
import com.coreedgelab.cel.health.RequestResult;
import com.coreedgelab.cel.health.SelfStatus;

/** 應用程式自己的狀態，以及申請成為受管應用程式。任何應用程式都能用，只回呼叫端自己的資料；所有方法都不丟例外。綁定：action com.coreedgelab.cel.health.ICelHealth、套件 com.coreedgelab.celshell。 @en Your app's own state, and asking to become a managed app. Any app may use it; it only answers about the calling app itself. No method throws. Bind with action com.coreedgelab.cel.health.ICelHealth in package com.coreedgelab.celshell. */
interface ICelHealth {
    // status 數值與 ICelNetwork／ICelDevice 相同，方便共用處理。
    /** 已完成。 @en Done. */
    const int STATUS_APPLIED     = 0;
    /** 已接受，等管理者核准。 @en Accepted; waiting for an administrator. */
    const int STATUS_PENDING     = 1;
    /** 不允許；reason 說明原因。 @en Refused; reason says why. */
    const int STATUS_DENIED      = 2;
    /** 這台裝置做不到；reason 說明原因。 @en Not possible on this device; reason says why. */
    const int STATUS_UNSUPPORTED = 3;
    /** 參數不合法。 @en Invalid parameters. */
    const int STATUS_INVALID     = 4;
    /** 其他失敗。 @en Other failure. */
    const int STATUS_ERROR       = 5;

    /** 前景：鎖定時全螢幕顯示的那一支。 @en Foreground: the app shown full screen while the device is locked. */
    const String ROLE_FOREGROUND = "fg";
    /** 背景：在背景持續執行。 @en Background: kept running in the background. */
    const String ROLE_BACKGROUND = "bg";

    // 申請的狀態（SelfStatus.request、RequestResult.state）。
    /** 沒有申請。 @en No request. */
    const String REQ_NONE     = "none";
    /** 等管理者核准。 @en Waiting for an administrator. */
    const String REQ_PENDING  = "pending";
    /** 已核准（包含自動核准）。 @en Approved (automatically or by an administrator). */
    const String REQ_APPROVED = "approved";
    /** 管理者拒絕。 @en Refused by an administrator. */
    const String REQ_DENIED   = "denied";
    /** 沒有在期限內處理。 @en Not handled in time. */
    const String REQ_EXPIRED  = "expired";
    /** 核准了，但沒有套用成功；reason 說明原因。 @en Approved but could not be applied; reason says why. */
    const String REQ_FAILED   = "failed";

    // 原因碼：程式判斷用這個（或 status），不要比對 detail。只增不刪；不認得的碼請照 status 處理。
    /** 呼叫端沒有對應的應用程式（例如隔離行程）。 @en The caller has no app package (for example an isolated process). */
    const String REASON_UNKNOWN_CALLER    = "unknown_caller";
    /** 呼叫端的 uid 有多個套件，分不出是哪一個。 @en The caller's uid has several packages, so it is not clear which app is asking. */
    const String REASON_SHARED_UID        = "shared_uid";
    /** 系統程式不能申請。 @en System processes cannot ask. */
    const String REASON_SYSTEM_CALLER     = "system_caller";
    /** 已經是受管應用程式。 @en Already a managed app. */
    const String REASON_ALREADY_MANAGED   = "already_managed";
    /** 在 API 允許清單裡（簽章相符），自動核准。 @en On the API allowlist with a matching certificate, so approved automatically. */
    const String REASON_AUTO_APPROVED     = "auto_approved";
    /** 等管理者核准。 @en Waiting for an administrator. */
    const String REASON_PENDING_APPROVAL  = "pending_approval";
    /** 管理者拒絕過，24 小時內不能再申請。 @en Refused by an administrator; you cannot ask again within 24 hours. */
    const String REASON_RECENTLY_DENIED   = "recently_denied";
    /** 申請太頻繁。 @en Asked too often. */
    const String REASON_RATE_LIMITED      = "rate_limited";
    /** 等待核准的申請已經太多。 @en Too many requests are already waiting. */
    const String REASON_QUEUE_FULL        = "queue_full";
    /** 這台裝置關閉了應用程式申請。 @en This device does not accept requests from apps. */
    const String REASON_REQUESTS_OFF      = "requests_off";
    /** role 不是 "fg" 或 "bg"。 @en role is not "fg" or "bg". */
    const String REASON_BAD_ROLE          = "bad_role";
    /** 說明超過 100 個字元。 @en The note is longer than 100 characters. */
    const String REASON_NOTE_TOO_LONG     = "note_too_long";
    /** 受管應用程式清單放不下了。 @en The managed app list is full. */
    const String REASON_LIST_FULL         = "list_full";
    /** 申請之後應用程式換了簽章。 @en The app's certificate changed after it asked. */
    const String REASON_SIGNATURE_CHANGED = "signature_changed";
    /** 應用程式已經不在裝置上。 @en The app is no longer on the device. */
    const String REASON_NOT_INSTALLED     = "not_installed";
    /** 平台寫不進申請紀錄，所以沒有建立。 @en The platform could not save the request, so nothing was created. */
    const String REASON_RECORD_FAILED     = "record_failed";
    /** 平台內部錯誤。 @en Internal platform error. */
    const String REASON_INTERNAL          = "internal";

    /**
     * 這台裝置、這個呼叫端可以用哪些功能。
     * @en What this device offers to this caller.
     */
    HealthCapabilities getCapabilities();

    /**
     * 自己的狀態：有沒有受管、角色、監督狀態，以及自己的申請到哪了。只回呼叫端自己的資料。
     * @en Your own state: whether you are managed, your role, the supervisor's state for you, and where your request stands. Only about the calling app.
     */
    SelfStatus getSelfStatus();

    /**
     * 申請成為受管應用程式。在 API 允許清單裡（那一筆寫成 套件:SHA-256，而且簽章相符）就自動核准、回 APPLIED；否則回 PENDING，等管理者在主控台核准。等待中再呼叫回同一筆申請。同一個應用程式每 10 秒最多申請一次；被拒絕後 24 小時內不能再申請；24 小時沒有處理就逾時，之後可以再申請。不會鎖定或解除鎖定裝置。
     * @en Ask to become a managed app. If you are on the API allowlist (an entry written as package:SHA-256 that matches your certificate) you are approved at once and get APPLIED; otherwise you get PENDING and an administrator approves or refuses in the console. Asking again while waiting returns the same request. At most once every 10 seconds per app; after a refusal you cannot ask again for 24 hours; a request not handled within 24 hours expires and you may ask again. It never locks or unlocks the device.
     */
    RequestResult requestManaged(in ManagedRequest req);
}
