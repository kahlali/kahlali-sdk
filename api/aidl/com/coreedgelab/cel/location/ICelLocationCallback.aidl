// Lali 客戶 API — 定位狀態回呼（草案 v1）
//
// ⛔ 這裡**沒有**座標推播。要位置更新請用標準 `LocationManager.requestLocationUpdates()`：
//    取樣頻率、精度、省電策略都是 app 的業務決策，平台不代為決定。
package com.coreedgelab.cel.location;

import com.coreedgelab.cel.location.LocationState;

/** 定位狀態回呼（沒有座標推播；座標用標準 LocationManager）。 @en Location state callback. There are no position updates here: use LocationManager.requestLocationUpdates(). */
oneway interface ICelLocationCallback {
    /**
     * 定位狀態改變（總開關、provider 啟用狀態、衛星數、取得新 fix）。
     * @en Location state changed (master switch, providers, satellite count, a new fix).
     */
    void onLocationStateChanged(in LocationState state);
}
