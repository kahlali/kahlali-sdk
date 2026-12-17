# AIDL 參考

<!-- generated: tools/gen-reference.py -->

> 由 `tools/gen-reference.py` 從 `api/aidl/` 產生。請勿手改，改原始檔後重跑工具。

給裝置上 Android 應用程式用的介面，綁定方式見〈[AIDL 使用](../03-aidl.md)〉。介面只增不刪：凍結的版本永遠不變，所以標 *v2 起* 的方法或欄位，只有在 `getInterfaceVersion()` 回 2 以上時才有。

## 目錄

- **介面**: [`ICelDevice`](#iceldevice), [`ICelHealth`](#icelhealth), [`ICelLocation`](#icellocation), [`ICelNetwork`](#icelnetwork), [`ICelLocationCallback`](#icellocationcallback), [`ICelNetworkCallback`](#icelnetworkcallback)
- **資料型別（parcelable）**: [`ApplyResult`](#applyresult), [`DeviceCapabilities`](#devicecapabilities), [`IdResult`](#idresult), [`SelfState`](#selfstate), [`HealthCapabilities`](#healthcapabilities), [`ManagedRequest`](#managedrequest), [`RequestResult`](#requestresult), [`SelfStatus`](#selfstatus), [`LocationCapabilities`](#locationcapabilities), [`LocationState`](#locationstate), [`ApplyResult`](#applyresult), [`EthernetConfig`](#ethernetconfig), [`LinkStatus`](#linkstatus), [`MobileConfig`](#mobileconfig), [`MobileDiagnosis`](#mobilediagnosis), [`NetCapabilities`](#netcapabilities), [`NetStatus`](#netstatus), [`RecoveryStatus`](#recoverystatus), [`SoftApConfig`](#softapconfig), [`WifiScanEntry`](#wifiscanentry), [`WifiState`](#wifistate), [`WifiStationConfig`](#wifistationconfig)
- **列舉**: [`LinkType`](#linktype), [`RecoveryRung`](#recoveryrung), [`SimState`](#simstate), [`WifiConnectPhase`](#wificonnectphase), [`WifiFailure`](#wififailure), [`WifiSecurity`](#wifisecurity)

## 介面

### ICelDevice

`com.coreedgelab.cel.device.ICelDevice` · 模組 `cel-device` · v1 起

裝置管理：重新開機、裝置識別碼、時間與時區、自己的受管／鎖定狀態。只給受管應用程式；所有方法都不丟例外。綁定：action com.coreedgelab.cel.device.ICelDevice、套件 com.coreedgelab.celshell。

**常數**

| 名稱 | 值 | 說明 |
|---|---|---|
| `STATUS_APPLIED` | `0` | 已完成，而且讀回相符。 |
| `STATUS_PENDING` | `1` | 已接受，稍後執行（重新開機）。 |
| `STATUS_DENIED` | `2` | 不允許；reason 說明原因。 |
| `STATUS_UNSUPPORTED` | `3` | 這台裝置做不到；reason 說明原因。 |
| `STATUS_INVALID` | `4` | 參數不合法。 |
| `STATUS_ERROR` | `5` | 其他失敗。 |
| `REASON_NOT_MANAGED` | `"not_managed"` | 呼叫端不是受管應用程式。 |
| `REASON_SIGNATURE_MISMATCH` | `"signature_mismatch"` | 呼叫端的簽章跟裝置上記的不同。 |
| `REASON_NOT_IN_ALLOWLIST` | `"not_in_allowlist"` | 改時間需要在 API 允許清單裡。 |
| `REASON_NOT_PINNED` | `"not_pinned"` | 允許清單裡那一筆沒有憑證指紋。 |
| `REASON_PERMISSION_MISSING` | `"permission_missing"` | 呼叫端自己沒有需要的 Android 權限。 |
| `REASON_REBOOT_TOO_SOON` | `"reboot_too_soon"` | 距離上一次由應用程式要求的重新開機還不到一小時。 |
| `REASON_RECENTLY_BOOTED` | `"recently_booted"` | 開機還不到 10 分鐘。 |
| `REASON_UPDATE_IN_PROGRESS` | `"update_in_progress"` | 系統更新進行中。 |
| `REASON_REBOOT_PENDING` | `"reboot_pending"` | 裝置本來就要重新開機了（每日排程）。 |
| `REASON_CALL_IN_PROGRESS` | `"call_in_progress"` | 通話中。 |
| `REASON_AUTO_TIME_ON` | `"auto_time_on"` | 自動校時開著，不能手動改時間。 |
| `REASON_AUTO_TIME_ZONE_ON` | `"auto_time_zone_on"` | 自動時區開著，不能手動改時區。 |
| `REASON_TIME_OUT_OF_RANGE` | `"time_out_of_range"` | 時間超出合理範圍。 |
| `REASON_BAD_TIME_ZONE` | `"bad_time_zone"` | 不認得的時區 ID。 |
| `REASON_BAD_SLOT` | `"bad_slot"` | 沒有這個 SIM 卡槽。 |
| `REASON_NOT_DEVICE_OWNER` | `"not_device_owner"` | CelShell 不是這台裝置的 Device Owner。 |
| `REASON_MANAGED_BY_HOST` | `"managed_by_host"` | Android 跑在容器裡，這項由主機管理。 |
| `REASON_NO_MODEM` | `"no_modem"` | 沒有行動網路硬體。 |
| `REASON_NO_WIFI` | `"no_wifi"` | 沒有 Wi-Fi 硬體。 |
| `REASON_NOT_READABLE` | `"not_readable"` | 系統沒有回傳這個值。 |
| `REASON_RECORD_FAILED` | `"record_failed"` | 平台寫不進保護用的紀錄，所以沒有執行。 |
| `REASON_NOT_APPLIED` | `"not_applied"` | 送出了，但讀回不符。 |
| `REASON_INTERNAL` | `"internal"` | 平台內部錯誤。 |

**方法**

#### `getCapabilities`

```aidl
DeviceCapabilities getCapabilities()
```

*v1 起*

這台裝置、這個呼叫端可以用哪些功能。不是受管應用程式時 status 為 DENIED，其他欄位都是 false。

#### `getSelfState`

```aidl
SelfState getSelfState()
```

*v1 起*

自己的狀態：有沒有受管、裝置現在有沒有鎖定。

#### `reboot`

```aidl
ApplyResult reboot()
```

*v1 起*

重新開機。接受時回 PENDING，幾秒內重開；請先存好資料再呼叫。整台裝置每小時最多一次（所有應用程式合計），開機 10 分鐘內、系統更新中、通話中都會拒絕。一小時是用裝置自己的計時算的，不看時鐘，改時間沒有用；裝置在那之後重開過的話，要從這次開機起算滿一小時。接受後就算平台沒有真的重開，也算用掉一次。每次要求（包含被拒絕的）都會留在裝置的操作紀錄。

#### `getSerial`

```aidl
IdResult getSerial()
```

*v1 起*

裝置序號。容器版沒有硬體序號，回這份安裝的識別碼（source 為 "install_id"）。

#### `getImei`

```aidl
IdResult getImei(int slot)
```

*v1 起*

IMEI。slot 從 0 起算。呼叫端自己要有 READ_PHONE_STATE 權限，沒有就回 DENIED／permission_missing。

#### `getWifiMac`

```aidl
IdResult getWifiMac()
```

*v1 起*

Wi-Fi 的出廠 MAC 位址（不是連線時用的隨機位址）。

#### `setTime`

```aidl
ApplyResult setTime(long epochMs)
```

*v1 起*

設定時鐘，Unix 毫秒（UTC）。自動校時開著時拒絕。範圍：系統建置日期（最早 2025-01-01）到 2037-12-31。除了受管，還要在 API 允許清單裡、而且有憑證指紋。

#### `setTimeZone`

```aidl
ApplyResult setTimeZone(String zoneId)
```

*v1 起*

設定時區（IANA ID，例如 "Asia/Taipei"，大小寫要一致）。自動時區開著時拒絕。授權同 setTime。

#### `setAutoTime`

```aidl
ApplyResult setAutoTime(boolean enabled)
```

*v1 起*

自動校時開關。授權同 setTime。

### ICelHealth

`com.coreedgelab.cel.health.ICelHealth` · 模組 `cel-health` · v1 起

應用程式自己的狀態，以及申請成為受管應用程式。任何應用程式都能用，只回呼叫端自己的資料；所有方法都不丟例外。綁定：action com.coreedgelab.cel.health.ICelHealth、套件 com.coreedgelab.celshell。

**常數**

| 名稱 | 值 | 說明 |
|---|---|---|
| `STATUS_APPLIED` | `0` | 已完成。 |
| `STATUS_PENDING` | `1` | 已接受，等管理者核准。 |
| `STATUS_DENIED` | `2` | 不允許；reason 說明原因。 |
| `STATUS_UNSUPPORTED` | `3` | 這台裝置做不到；reason 說明原因。 |
| `STATUS_INVALID` | `4` | 參數不合法。 |
| `STATUS_ERROR` | `5` | 其他失敗。 |
| `ROLE_FOREGROUND` | `"fg"` | 前景：鎖定時全螢幕顯示的那一支。 |
| `ROLE_BACKGROUND` | `"bg"` | 背景：在背景持續執行。 |
| `REQ_NONE` | `"none"` | 沒有申請。 |
| `REQ_PENDING` | `"pending"` | 等管理者核准。 |
| `REQ_APPROVED` | `"approved"` | 已核准（包含自動核准）。 |
| `REQ_DENIED` | `"denied"` | 管理者拒絕。 |
| `REQ_EXPIRED` | `"expired"` | 沒有在期限內處理。 |
| `REQ_FAILED` | `"failed"` | 核准了，但沒有套用成功；reason 說明原因。 |
| `REASON_UNKNOWN_CALLER` | `"unknown_caller"` | 呼叫端沒有對應的應用程式（例如隔離行程）。 |
| `REASON_SHARED_UID` | `"shared_uid"` | 呼叫端的 uid 有多個套件，分不出是哪一個。 |
| `REASON_SYSTEM_CALLER` | `"system_caller"` | 系統程式不能申請。 |
| `REASON_ALREADY_MANAGED` | `"already_managed"` | 已經是受管應用程式。 |
| `REASON_AUTO_APPROVED` | `"auto_approved"` | 在 API 允許清單裡（簽章相符），自動核准。 |
| `REASON_PENDING_APPROVAL` | `"pending_approval"` | 等管理者核准。 |
| `REASON_RECENTLY_DENIED` | `"recently_denied"` | 管理者拒絕過，24 小時內不能再申請。 |
| `REASON_RATE_LIMITED` | `"rate_limited"` | 申請太頻繁。 |
| `REASON_QUEUE_FULL` | `"queue_full"` | 等待核准的申請已經太多。 |
| `REASON_REQUESTS_OFF` | `"requests_off"` | 這台裝置關閉了應用程式申請。 |
| `REASON_BAD_ROLE` | `"bad_role"` | role 不是 "fg" 或 "bg"。 |
| `REASON_NOTE_TOO_LONG` | `"note_too_long"` | 說明超過 100 個字元。 |
| `REASON_LIST_FULL` | `"list_full"` | 受管應用程式清單放不下了。 |
| `REASON_SIGNATURE_CHANGED` | `"signature_changed"` | 申請之後應用程式換了簽章。 |
| `REASON_NOT_INSTALLED` | `"not_installed"` | 應用程式已經不在裝置上。 |
| `REASON_RECORD_FAILED` | `"record_failed"` | 平台寫不進申請紀錄，所以沒有建立。 |
| `REASON_INTERNAL` | `"internal"` | 平台內部錯誤。 |

**方法**

#### `getCapabilities`

```aidl
HealthCapabilities getCapabilities()
```

*v1 起*

這台裝置、這個呼叫端可以用哪些功能。

#### `getSelfStatus`

```aidl
SelfStatus getSelfStatus()
```

*v1 起*

自己的狀態：有沒有受管、角色、監督狀態，以及自己的申請到哪了。只回呼叫端自己的資料。

#### `requestManaged`

```aidl
RequestResult requestManaged(in ManagedRequest req)
```

*v1 起*

申請成為受管應用程式。在 API 允許清單裡（那一筆寫成 套件:SHA-256，而且簽章相符）就自動核准、回 APPLIED；否則回 PENDING，等管理者在主控台核准。等待中再呼叫回同一筆申請。同一個應用程式每 10 秒最多申請一次；被拒絕後 24 小時內不能再申請；24 小時沒有處理就逾時，之後可以再申請。不會鎖定或解除鎖定裝置。

### ICelLocation

`com.coreedgelab.cel.location.ICelLocation` · 模組 `cel-location` · v1 起

定位能力與開關。刻意不提供座標：座標走標準 LocationManager。綁定：action com.coreedgelab.cel.location.ICelLocation、套件 com.coreedgelab.celshell。

**常數**

| 名稱 | 值 | 說明 |
|---|---|---|
| `STATUS_APPLIED` | `0` | 已套用且讀回相符。 |
| `STATUS_PENDING` | `1` | 已送出，結果以 onLocationStateChanged 通知。 |
| `STATUS_DENIED` | `2` | 呼叫端不在 API 允許清單。 |
| `STATUS_UNSUPPORTED` | `3` | 這台沒有這個能力。 |
| `STATUS_INVALID` | `4` | 參數不合法。 |
| `STATUS_ERROR` | `5` | 其他失敗。 |

**方法**

#### `getCapabilities`

```aidl
LocationCapabilities getCapabilities()
```

*v1 起*

這台有什麼定位能力。沒有網路定位服務的映像上 hasNetworkProvider 為 false：收不到 GNSS 訊號的地方（例如室內）就沒有位置，請把依賴網路定位的功能收起來，不要讓它靜默失效。

#### `getState`

```aidl
LocationState getState()
```

*v1 起*

定位當下狀態（含 GMS 私有旗標與衛星數）。

#### `setLocationEnabled`

```aidl
int setLocationEnabled(boolean enabled)
```

*v1 起*

切換系統定位總開關（需要平台有、應用程式沒有的權限；Device Owner 也可以用 DevicePolicyManager.setLocationEnabled）。冪等：已是要求的狀態就回 APPLIED。

#### `requestFix`

```aidl
int requestFix()
```

*v1 起*

立刻取一次定位。非同步：回 STATUS_PENDING；取得定位（或逾時）時呼叫 onLocationStateChanged()；座標請用標準 API（last known location）讀。每次呼叫都會向可用的 provider 請求（正式映像只有 GNSS）；平台會限制呼叫頻率。平台開機時已經取過一次，固定安裝的設備可以不呼叫。

#### `registerCallback`

```aidl
void registerCallback(ICelLocationCallback cb)
```

*v1 起*

註冊狀態回呼。

#### `unregisterCallback`

```aidl
void unregisterCallback(ICelLocationCallback cb)
```

*v1 起*

取消註冊。

### ICelNetwork

`com.coreedgelab.cel.net.ICelNetwork` · 模組 `cel-net` · v1 起

網路管理。綁定：action com.coreedgelab.cel.net.ICelNetwork、套件 com.coreedgelab.celshell。授權看呼叫端身分（allowlist），應用程式不持有密碼或 token。只增不刪：先呼叫 getInterfaceVersion()。

**常數**

| 名稱 | 值 | 說明 |
|---|---|---|
| `STATUS_APPLIED` | `0` | 已寫入且讀回相符。 |
| `STATUS_PENDING` | `1` | 已接受、平台持續重試，收斂時發 onConfigSettled。不是失敗。 |
| `STATUS_DENIED` | `2` | 呼叫端不在 API 允許清單。 |
| `STATUS_UNSUPPORTED` | `3` | 這台／這個版本沒有這個能力（容器版的網路寫入一律如此）。 |
| `STATUS_INVALID` | `4` | 參數不合法。 |
| `STATUS_ERROR` | `5` | 其他失敗，見 detail。 |

**方法**

#### `getCapabilities`

```aidl
NetCapabilities getCapabilities()
```

*v1 起*

這塊板子實際有什麼。★ 決定 UI 要不要出現某功能，用這個，不要用機型字串猜。

#### `getStatus`

```aidl
NetStatus getStatus()
```

*v1 起*

整機快照。輕量，可輪詢，但事件請用 callback。

#### `getEthernet`

```aidl
EthernetConfig getEthernet()
```

*v1 起*

目前的乙太網路設定（讀回值）。

#### `getSoftAp`

```aidl
SoftApConfig getSoftAp()
```

*v1 起*

目前的熱點設定（讀回值）。

#### `getMobile`

```aidl
MobileConfig getMobile()
```

*v1 起*

目前的行動網路設定（讀回值）。

#### `isTetheringEnabled`

```aidl
boolean isTetheringEnabled()
```

*v1 起*

網路分享是否開著。

#### `registerCallback`

```aidl
void registerCallback(ICelNetworkCallback cb)
```

*v1 起*

註冊後平台會立即送一次 onStatus。同一個 binder 重複註冊視為一次。

#### `unregisterCallback`

```aidl
void unregisterCallback(ICelNetworkCallback cb)
```

*v1 起*

取消註冊。

#### `setEthernet`

```aidl
ApplyResult setEthernet(in EthernetConfig cfg)
```

*v1 起*

設定乙太網路（冪等、讀回確認、PENDING 時等 onConfigSettled）。

#### `setSoftAp`

```aidl
ApplyResult setSoftAp(in SoftApConfig cfg)
```

*v1 起*

設定熱點（契約同 setEthernet）。

#### `setMobile`

```aidl
ApplyResult setMobile(in MobileConfig cfg)
```

*v1 起*

設定行動網路（契約同 setEthernet）。

#### `setTethering`

```aidl
ApplyResult setTethering(boolean enabled)
```

*v1 起*

開關網路分享（契約同 setEthernet）。

#### `setWifiEnabled`

```aidl
ApplyResult setWifiEnabled(boolean enabled)
```

*v1 起*

Wi-Fi 總開關。與連線分開：關掉不會清除保存的站台。

#### `startWifiScan`

```aidl
ApplyResult startWifiScan()
```

*v1 起*

請求一次掃描。非同步：回 STATUS_PENDING 表示已送出；結果經 onWifiScanResults() 送達（約 2-6 秒，依晶片與環境而定）。平台不受 Android 的掃描頻率限制，但每次掃描都會打斷資料傳輸：「重新整理」鈕不要接成連發。

#### `getLastScanResults`

```aidl
WifiScanEntry[] getLastScanResults()
```

*v1 起*

最後一次掃描結果（快取，不會掃描）。第一次掃描前是空的：先呼叫 startWifiScan() 並等 callback。呼叫端沒有 ACCESS_FINE_LOCATION 時 BSSID 為空。

#### `connectWifi`

```aidl
ApplyResult connectWifi(in WifiStationConfig cfg)
```

*v1 起*

連線到指定站台。非同步：回 STATUS_PENDING 後，進度與結果經 onWifiStateChanged() 送達（CONNECTING、AUTHENTICATING、OBTAINING_IP、CONNECTED，或 FAILED 加 WifiFailure）。不要輪詢 getWifiState() 判斷是否完成。

#### `forgetWifi`

```aidl
ApplyResult forgetWifi(String ssid)
```

*v1 起*

忘記（刪除）已保存的站台。目前正連著該站台則會斷線。

#### `getSavedWifiNetworks`

```aidl
String[] getSavedWifiNetworks()
```

*v1 起*

已保存的站台 SSID 清單（開機會自動連的那些）。

#### `getWifiState`

```aidl
WifiState getWifiState()
```

*v1 起*

Wi-Fi station 當下狀態（含最後一次失敗原因）。

#### `getMobileDiagnosis`

```aidl
MobileDiagnosis getMobileDiagnosis()
```

*v1 起*

一次性判讀「行動網路為什麼不通」：平台政策的期望值與實際值，以及應用程式自己拼不出來的結論。見 MobileDiagnosis。

#### `getRecoveryStatus`

```aidl
RecoveryStatus getRecoveryStatus()
```

*v1 起*

連線自癒狀態（唯讀）。healthy 為 false 時平台正在跑自癒階梯：停止你自己的重試風暴，顯示狀態並等待；stuck=true 代表要有人到設備現場。刻意沒有觸發任何一級的方法。

### ICelLocationCallback

`com.coreedgelab.cel.location.ICelLocationCallback` · 模組 `cel-location` · v1 起 · 回呼介面（由你的應用程式實作；全部是單向呼叫）

定位狀態回呼（沒有座標推播；座標用標準 LocationManager）。

**方法**

#### `onLocationStateChanged`

```aidl
void onLocationStateChanged(in LocationState state)
```

*v1 起*

定位狀態改變（總開關、provider 啟用狀態、衛星數、取得新 fix）。

### ICelNetworkCallback

`com.coreedgelab.cel.net.ICelNetworkCallback` · 模組 `cel-net` · v1 起 · 回呼介面（由你的應用程式實作；全部是單向呼叫）

網路事件回呼。用 ICelNetwork.registerCallback 註冊；全部是 oneway。

**方法**

#### `onDefaultLinkChanged`

```aidl
void onDefaultLinkChanged(LinkType previous, LinkType current)
```

*v1 起*

預設網路換了（例如插上網路線，ETHERNET 取代 CELLULAR）。這只是通知：既有 socket 不會搬過去；需要跟著換網的長連線請自己重建。

#### `onLinkChanged`

```aidl
void onLinkChanged(in LinkStatus link)
```

*v1 起*

任一鏈路狀態改變（up/down、取得 IP、validated 變化）。

#### `onConfigSettled`

```aidl
void onConfigSettled(String kind, boolean success, @nullable String detail)
```

*v1 起*

先前回 PENDING 的設定已收斂（或最終失敗）。kind："ethernet"、"softap"、"wifi"、"mobile" 或 "tethering"。

#### `onStatus`

```aidl
void onStatus(in NetStatus status)
```

*v1 起*

整機快照（註冊當下平台會先送一次，之後只在有變化時送）。

#### `onWifiScanResults`

```aidl
void onWifiScanResults(in WifiScanEntry[] results, long timestampMs)
```

*v1 起*

掃描結果（startWifiScan() 之後，或系統自己掃描時）。用 timestampMs 分辨新舊。BSSID 是否填入依呼叫端的定位權限而定，見 getLastScanResults()。

#### `onWifiStateChanged`

```aidl
void onWifiStateChanged(in WifiState state)
```

*v1 起*

Wi-Fi station 狀態改變（進度、成功、失敗）。失敗時 state.failure 會指出是不是密碼錯：這是 connectWifi() 唯一可靠的結果。

#### `onRecoveryStateChanged`

```aidl
void onRecoveryStateChanged(in RecoveryStatus status)
```

*v1 起*

自癒狀態改變（開始、升到下一級、恢復、卡死）。用它來暫停你自己的重試，並顯示現場人員需要知道的事。

## 資料型別（parcelable）

### ApplyResult

`com.coreedgelab.cel.device.ApplyResult` · 模組 `cel-device` · v1 起

動作的結果。

**欄位**

| 欄位 | 型別 | 說明 | |
|---|---|---|---|
| `status` | `int` | ICelDevice.STATUS_*。 | v1 起 |
| `reason` | `@nullable String` | 原因碼，ICelDevice.REASON_*；成功時為 null。 | v1 起 |
| `detail` | `@nullable String` | 給人看的英文說明，內容可能改變，不要拿來判斷。 | v1 起 |
| `retryAfterMs` | `long` | 多久之後再試才有機會通過（毫秒）；0 表示不適用或不知道。 | v1 起 |

### DeviceCapabilities

`com.coreedgelab.cel.device.DeviceCapabilities` · 模組 `cel-device` · v1 起

這台裝置、這個呼叫端能用的裝置管理功能。用它決定要不要顯示相關按鈕。

**欄位**

| 欄位 | 型別 | 說明 | |
|---|---|---|---|
| `status` | `int` | ICelDevice.STATUS_APPLIED；呼叫端不能用這個介面時為 STATUS_DENIED。 | v1 起 |
| `reason` | `@nullable String` | status 不是 APPLIED 時的原因碼。 | v1 起 |
| `canReboot` | `boolean` | 可以重新開機（次數與時間限制另計）。 | v1 起 |
| `canReadSerial` | `boolean` | 有序號可讀。 | v1 起 |
| `canReadImei` | `boolean` | 有行動網路硬體（讀 IMEI 另外要 READ_PHONE_STATE）。 | v1 起 |
| `canReadWifiMac` | `boolean` | 可以讀 Wi-Fi 出廠 MAC。 | v1 起 |
| `canSetTime` | `boolean` | 這台裝置可以設定時鐘。 | v1 起 |
| `canSetTimeZone` | `boolean` | 這台裝置可以設定時區。 | v1 起 |
| `canSetAutoTime` | `boolean` | 這台裝置可以切換自動校時。 | v1 起 |
| `isTimeAuthorized` | `boolean` | 呼叫端有沒有改時間的授權（API 允許清單＋憑證指紋）。 | v1 起 |
| `limitedBy` | `@nullable String` | 有功能因為裝置的設定方式而不能用時的原因碼（not_device_owner 或 managed_by_host）；沒有就 null。 | v1 起 |

### IdResult

`com.coreedgelab.cel.device.IdResult` · 模組 `cel-device` · v1 起

一個識別碼。平台不會把值寫進紀錄；你的應用程式也請不要寫。

**欄位**

| 欄位 | 型別 | 說明 | |
|---|---|---|---|
| `status` | `int` | ICelDevice.STATUS_*；讀到時為 STATUS_APPLIED。 | v1 起 |
| `reason` | `@nullable String` | 原因碼，ICelDevice.REASON_*；成功時為 null。 | v1 起 |
| `detail` | `@nullable String` | 給人看的英文說明，不要拿來判斷。 | v1 起 |
| `value` | `@nullable String` | 值；沒讀到時為 null。 | v1 起 |
| `source` | `@nullable String` | 值的來源："hardware" 或 "install_id"（容器版的序號）；沒讀到時為 null。 | v1 起 |

### SelfState

`com.coreedgelab.cel.device.SelfState` · 模組 `cel-device` · v1 起

呼叫端自己的狀態，只讀。

**欄位**

| 欄位 | 型別 | 說明 | |
|---|---|---|---|
| `status` | `int` | ICelDevice.STATUS_APPLIED；不是受管應用程式或簽章不符時為 STATUS_DENIED。 | v1 起 |
| `reason` | `@nullable String` | status 不是 APPLIED 時的原因碼。 | v1 起 |
| `managed` | `boolean` | 是不是受管應用程式。 | v1 起 |
| `locked` | `boolean` | 裝置設定為鎖定模式。 | v1 起 |
| `lockTaskActive` | `boolean` | 畫面現在真的鎖在受管應用程式。 | v1 起 |

### HealthCapabilities

`com.coreedgelab.cel.health.HealthCapabilities` · 模組 `cel-health` · v1 起

這台裝置、這個呼叫端能用的 ICelHealth 功能。

**欄位**

| 欄位 | 型別 | 說明 | |
|---|---|---|---|
| `status` | `int` | ICelHealth.STATUS_APPLIED；呼叫端不能用時為其他值。 | v1 起 |
| `reason` | `@nullable String` | status 不是 APPLIED 時的原因碼。 | v1 起 |
| `canReadSelf` | `boolean` | 可以讀自己的狀態。 | v1 起 |
| `canRequestManaged` | `boolean` | 可以申請成為受管應用程式（已經受管時為 false）。 | v1 起 |
| `requestLimitedBy` | `@nullable String` | canRequestManaged 為 false 時的原因碼；沒有就 null。 | v1 起 |
| `wouldAutoApprove` | `boolean` | 現在申請會不會自動核准（在 API 允許清單裡、簽章相符）。 | v1 起 |

### ManagedRequest

`com.coreedgelab.cel.health.ManagedRequest` · 模組 `cel-health` · v1 起

申請的內容。

### RequestResult

`com.coreedgelab.cel.health.RequestResult` · 模組 `cel-health` · v1 起

申請成為受管應用程式的結果。

**欄位**

| 欄位 | 型別 | 說明 | |
|---|---|---|---|
| `status` | `int` | ICelHealth.STATUS_*：APPLIED＝已經是受管應用程式；PENDING＝等管理者核准。 | v1 起 |
| `reason` | `@nullable String` | 原因碼，ICelHealth.REASON_*。 | v1 起 |
| `detail` | `@nullable String` | 給人看的英文說明，內容可能改變，不要拿來判斷。 | v1 起 |
| `requestId` | `@nullable String` | 申請編號；沒有建立申請時為 null。 | v1 起 |
| `retryAfterMs` | `long` | 多久之後再試才有機會通過（毫秒）；0 表示不適用。 | v1 起 |
| `expiresAtMs` | `long` | 等待中的申請什麼時候逾時（Unix 毫秒）；0 表示不適用。 | v1 起 |

### SelfStatus

`com.coreedgelab.cel.health.SelfStatus` · 模組 `cel-health` · v1 起

呼叫端自己的狀態，只讀。裝置與監督的欄位只在受管時填，非受管時一律是 false／0。

**欄位**

| 欄位 | 型別 | 說明 | |
|---|---|---|---|
| `status` | `int` | ICelHealth.STATUS_APPLIED；讀不到時為其他值。 | v1 起 |
| `reason` | `@nullable String` | status 不是 APPLIED 時的原因碼。 | v1 起 |
| `managed` | `boolean` | 是不是受管應用程式。 | v1 起 |
| `locked` | `boolean` | 裝置設定為鎖定模式（只在受管時填）。 | v1 起 |
| `lockTaskActive` | `boolean` | 畫面現在真的鎖在受管應用程式（只在受管時填）。 | v1 起 |
| `supervised` | `boolean` | 監督者正在看著它，結束時會自動重新啟動。 | v1 起 |
| `stopped` | `boolean` | 管理者把它停了，不會自動重新啟動。 | v1 起 |
| `coolingDown` | `boolean` | 連續結束太多次，暫停重新啟動中。 | v1 起 |
| `gaveUp` | `boolean` | 已經停止自動重新啟動，要管理者處理。 | v1 起 |
| `relaunchCount` | `int` | 連續被重新啟動的次數。 | v1 起 |
| `requestId` | `@nullable String` | 申請編號；沒有申請時為 null。 | v1 起 |
| `requestUpdatedAtMs` | `long` | 申請最後一次變化的時間（Unix 毫秒）；0 表示沒有。 | v1 起 |
| `requestReason` | `@nullable String` | request 為 failed 或 denied 時的原因碼。 | v1 起 |
| `retryAfterMs` | `long` | 多久之後可以再申請（毫秒）；0 表示現在就可以或不適用。 | v1 起 |

### LocationCapabilities

`com.coreedgelab.cel.location.LocationCapabilities` · 模組 `cel-location` · v1 起

這台裝置實際有哪些定位能力。★ 決定 UI 要不要出現依賴網路定位的選項，用這個。

**欄位**

| 欄位 | 型別 | 說明 | |
|---|---|---|---|
| `hasGnss` | `boolean` | GNSS（GPS_PROVIDER），來自 vendor HAL。設備有 GNSS 硬體與 HAL 時為 true；容器版為 false。 | v1 起 |
| `hasFused` | `boolean` | FUSED_PROVIDER（AOSP 內建；沒有 Google 服務也有）。 | v1 起 |
| `hasNetworkProvider` | `boolean` | NETWORK_PROVIDER（以 Wi-Fi／基地台推算）。AOSP 本身沒有實作，所以沒有網路定位服務的映像上為 false：只有 GNSS，收不到 GNSS 訊號的地方（例如室內）沒有位置。 | v1 起 |
| `networkProviderSource` | `String` | 網路定位的來源，讓你能顯示為什麼沒有："gms" 或 "none"。 | v1 起 |
| `canControlMasterSwitch` | `boolean` | 平台能否代你切換定位總開關（應用程式不行；Device Owner 可以用 DevicePolicyManager.setLocationEnabled）。 | v1 起 |

### LocationState

`com.coreedgelab.cel.location.LocationState` · 模組 `cel-location` · v1 起

定位當下狀態。皆為讀回值。

**欄位**

| 欄位 | 型別 | 說明 | |
|---|---|---|---|
| `masterSwitchOn` | `boolean` | 系統定位總開關（Settings.Secure LOCATION_MODE）。關掉時所有 provider 都不給座標。 | v1 起 |
| `gnssEnabled` | `boolean` | GNSS provider 是否啟用。 | v1 起 |
| `networkEnabled` | `boolean` | 網路定位 provider 是否啟用。 | v1 起 |
| `gmsAccuracySwitchOn` | `boolean` | 有安裝網路定位服務時，它的精準度開關；沒有時恆為 false。 | v1 起 |
| `satellitesVisible` | `int` | 目前可見 / 實際用於定位的衛星數；不可得時 -1。 | v1 起 |
| `satellitesUsed` | `int` | 定位實際使用的衛星數；不可得時 -1。 | v1 起 |
| `lastFixAgeMs` | `long` | 距最後一次 fix 的毫秒數；從未定位過為 -1。 | v1 起 |
| `lastFixSource` | `String` | 最後一次 fix 的來源："gps" \| "fused" \| "network" \| ""。 | v1 起 |

### ApplyResult

`com.coreedgelab.cel.net.ApplyResult` · 模組 `cel-net` · v1 起

每一個 setter 的結果。

**欄位**

| 欄位 | 型別 | 說明 | |
|---|---|---|---|
| `status` | `int` | ICelNetwork.STATUS_* 其中之一。APPLIED：已寫入並讀回，讀回值相符。PENDING：已接受但尚未收斂（例如 SIM 尚未就緒、介面尚未 up）；平台會持續重試，結果以 ICelNetworkCallback.onConfigSettled 回報。PENDING 不是失敗。DENIED：呼叫端不在 API 允許清單。UNSUPPORTED：這台設備或版本沒有這個能力（先問 getCapabilities()）；容器版的網路寫入一律回 UNSUPPORTED，detail 以 "managed_by_host" 開頭。INVALID：參數不合法。ERROR：其他失敗，見 detail。 | v1 起 |
| `detail` | `@nullable String` | 補充說明，給人看；只有開頭的 managed_by_host 可以拿來判斷。 | v1 起 |

### EthernetConfig

`com.coreedgelab.cel.net.EthernetConfig` · 模組 `cel-net` · v1 起

乙太網路設定。

**欄位**

| 欄位 | 型別 | 說明 | |
|---|---|---|---|
| `role` | `String` | "uplink"：一般上行（DHCP、具 INTERNET 能力，插上就可能成為預設網路）。"local"：本地網段（相機 LAN、直連設備），刻意不具 INTERNET 能力，所以永遠不會成為預設網路、也不會有預設路由。兩者互斥：要插上網路線就自動改走乙太網路，請用 uplink。 | v1 起 |
| `address` | `String` | "dhcp" 或 CIDR（"192.168.100.1/24"）。role=local 時才會用到 static。 | v1 起 |
| `gateway` | `@nullable String` | 空＝不產生 default route | v1 起 |
| `dns` | `String[]` | DNS 伺服器。 | v1 起 |

### LinkStatus

`com.coreedgelab.cel.net.LinkStatus` · 模組 `cel-net` · v1 起

單一鏈路的當下狀態。全部欄位皆為讀回值，不是「期望值」。

**欄位**

| 欄位 | 型別 | 說明 | |
|---|---|---|---|
| `type` | `LinkType` | 邏輯鏈路角色。 | v1 起 |
| `physicalName` | `@nullable String` | 實體介面名，僅供顯示/除錯。⛔ 不要拿來做邏輯判斷。 | v1 起 |
| `present` | `boolean` | 硬體/驅動存在（不代表有線插著）。 | v1 起 |
| `up` | `boolean` | L2 link up。 | v1 起 |
| `connected` | `boolean` | 取得 IP 位址且路由就緒。 | v1 起 |
| `validated` | `boolean` | 系統認定這條鏈路能通到外面（NET_CAPABILITY_VALIDATED）。設備若設成不做連線探測（封閉網路可能這樣設定），這個值恆為 true、不做任何探測：要知道你的伺服器到不到得了，就連它一次；不要只信這個旗標。 | v1 起 |
| `isDefault` | `boolean` | 這條鏈路是否為系統目前的 default network（決定沒指定網路時流量往哪走）。 | v1 起 |
| `metered` | `boolean` | 是否被視為計費網路（影響背景流量政策）。 | v1 起 |
| `ipv4` | `@nullable String` | "192.0.2.20/24" | v1 起 |
| `ipv6` | `@nullable String` | IPv6 位址與前綴。 | v1 起 |
| `gateway` | `@nullable String` | 預設閘道。 | v1 起 |
| `dns` | `String[]` | DNS 伺服器。 | v1 起 |
| `mtu` | `int` | MTU；不可得時 0。 | v1 起 |
| `ssid` | `@nullable String` | WIFI/SOFTAP 才有意義。 | v1 起 |
| `signalLevel` | `int` | WIFI 訊號 0-4；不適用時 -1。 | v1 起 |
| `radioTech` | `@nullable String` | CELLULAR 才有意義："LTE" / "NR" / "" 。 | v1 起 |

### MobileConfig

`com.coreedgelab.cel.net.MobileConfig` · 模組 `cel-net` · v1 起

行動網路設定。

**欄位**

| 欄位 | 型別 | 說明 | |
|---|---|---|---|
| `dataEnabled` | `boolean` | 行動數據開關。 | v1 起 |
| `roamingEnabled` | `boolean` | 漫遊開關。 | v1 起 |
| `preference` | `String` | 無線接取技術偏好的邏輯名："lte"、"lte_nr"、"lte_3g_2g"、"auto" 等；以 getCapabilities().supportedMobilePrefs 為準。不要傳 Android 的 network mode 數字。在無人值守設備上，含 2G/3G 的寬鬆設定在我們的測試中造成 LTE 反覆斷線。 | v1 起 |
| `apn` | `@nullable String` | null＝不動 APN | v1 起 |

### MobileDiagnosis

`com.coreedgelab.cel.net.MobileDiagnosis` · 模組 `cel-net` · v1 起

行動網路「為什麼不通」的一次性判讀（只放客戶應用程式自己拿不到的東西）。

**欄位**

| 欄位 | 型別 | 說明 | |
|---|---|---|---|
| `dataConnected` | `boolean` | 行動數據目前是否真的可用（有 PDN、有 IP）。 | v1 起 |
| `ratLive` | `String` | 實際使用的無線技術："LTE"、"NR"、"UMTS" 或 ""。 | v1 起 |
| `ratPolicy` | `String` | 平台期望的無線技術政策（邏輯名，例如 "lte" 或 "lte_nr"）。 | v1 起 |
| `ratPolicyEnforced` | `boolean` | 期望的政策是否已套到 modem（以讀回確認）。false 代表尚未生效；開機時可能發生：SIM 就緒前套用的設定會被靜默丟掉。 | v1 起 |
| `defaultDataSubAssigned` | `boolean` | 是否已指派預設數據 SIM。沒有的話，SIM 讀得到、也註冊上了，但永遠不會建立數據連線。 | v1 起 |
| `radioPowerOn` | `boolean` | modem radio 是否開啟（飛航模式/平台自癒關閉時為 false）。 | v1 起 |
| `simState` | `SimState` | SIM 卡狀態。 | v1 起 |
| `operatorName` | `String` | 電信商顯示名稱與 PLMN（"46689"）。空字串＝尚未註冊。 | v1 起 |
| `operatorNumeric` | `String` | PLMN（例 "46689"）；空字串＝尚未註冊。 | v1 起 |
| `signalLevel` | `int` | 訊號格數 0-4；不可得為 -1。 | v1 起 |
| `reason` | `String` | 平台對「為什麼不通」的判讀，給人看（不要拿來做程式分支）：例如 "ok"、"no_sim"、"sim_not_ready"、"no_default_data_sub"、"not_registered"、"rat_policy_not_enforced"、"radio_off"、"unknown"。 | v1 起 |
| `lastRecoveryAgeMs` | `long` | 距平台上一次執行行動網路自癒的毫秒數；從未執行為 -1。 | v1 起 |

### NetCapabilities

`com.coreedgelab.cel.net.NetCapabilities` · 模組 `cel-net` · v1 起

這塊板子/這版 image 實際支援哪些能力。全部由平台回答，不要用機型字串猜。

**欄位**

| 欄位 | 型別 | 說明 | |
|---|---|---|---|
| `apiVersion` | `int` | = ICelNetwork.VERSION | v1 起 |
| `hasEthernet` | `boolean` | 有乙太網路。 | v1 起 |
| `hasWifiStation` | `boolean` | 可以當 Wi-Fi station 連別人的 AP。 | v1 起 |
| `hasSoftAp` | `boolean` | 可以當熱點。 | v1 起 |
| `hasCellular` | `boolean` | 有行動網路。 | v1 起 |
| `hasTethering` | `boolean` | 可以分享網路。 | v1 起 |
| `supportedMobilePrefs` | `String[]` | 可設定的行動網路偏好字串（見 MobileConfig.preference）。 | v1 起 |
| `supportedApSecurity` | `String[]` | 可設定的 SoftAP 安全型態（見 SoftApConfig.security）。 | v1 起 |

### NetStatus

`com.coreedgelab.cel.net.NetStatus` · 模組 `cel-net` · v1 起

整機網路狀態快照。

**欄位**

| 欄位 | 型別 | 說明 | |
|---|---|---|---|
| `defaultLink` | `LinkType` | 目前 default network 的角色；沒有任何 default 時為 UNKNOWN。 | v1 起 |
| `links` | `LinkStatus[]` | 每條存在的鏈路一筆，含未連線者（present=false 的完全不列）。 | v1 起 |
| `timestampMs` | `long` | 快照時間（SystemClock.elapsedRealtime 基準，僅供比對新舊）。 | v1 起 |

### RecoveryStatus

`com.coreedgelab.cel.net.RecoveryStatus` · 模組 `cel-net` · v1 起

連線自癒狀態（唯讀）。回答「連不到伺服器，是我壞了還是網路壞了」。

**欄位**

| 欄位 | 型別 | 說明 | |
|---|---|---|---|
| `healthy` | `boolean` | 平台目前判定的連線健康狀態。false 代表自癒階梯正在運作。 | v1 起 |
| `rung` | `RecoveryRung` | 目前已升到哪一級。healthy=true 時為 NONE。 | v1 起 |
| `outageMs` | `long` | 對外連線中斷了多久（毫秒）；未中斷為 -1。 | v1 起 |
| `lastAction` | `RecoveryRung` | 上一次實際執行的自癒動作；從未執行為 NONE。 | v1 起 |
| `lastActionAgeMs` | `long` | 距上一次自癒動作的毫秒數；從未執行為 -1。 | v1 起 |
| `stuck` | `boolean` | 階梯已用盡仍未恢復；平台已停手等人處理。請顯示「需要現場處理」，不要繼續重試。 | v1 起 |
| `rebootsUsed` | `int` | 自癒過程已用掉的整機重開次數 / 上限（防迴圈）。 | v1 起 |
| `rebootsMax` | `int` | 自癒可用的整機重開上限。 | v1 起 |

### SoftApConfig

`com.coreedgelab.cel.net.SoftApConfig` · 模組 `cel-net` · v1 起

SoftAP（本機當 Wi-Fi 熱點）設定。

**欄位**

| 欄位 | 型別 | 說明 | |
|---|---|---|---|
| `enabled` | `boolean` | 熱點開關。 | v1 起 |
| `ssid` | `String` | 熱點名稱。 | v1 起 |
| `passphrase` | `@nullable String` | 寫入用；讀回時平台可能以空字串遮蔽（依角色權限）。 | v1 起 |
| `security` | `String` | "open" \| "wpa2" \| "wpa2wpa3"；以 getCapabilities().supportedApSecurity 為準。 | v1 起 |
| `autoStart` | `boolean` | 開機自動啟動。 | v1 起 |
| `shareUplink` | `boolean` | 是否把上行網路分享給連進來的裝置（= tethering）。 | v1 起 |

### WifiScanEntry

`com.coreedgelab.cel.net.WifiScanEntry` · 模組 `cel-net` · v1 起

掃描到的一個 Wi-Fi 站台。

**欄位**

| 欄位 | 型別 | 說明 | |
|---|---|---|---|
| `ssid` | `String` | 網路名稱。 | v1 起 |
| `bssid` | `@nullable String` | BSSID（AP 的 MAC）。預設為空：只有呼叫端應用程式自己持有 ACCESS_FINE_LOCATION 時才填，因為 BSSID 可以推出位置，Android 用定位權限保護它。 | v1 起 |
| `security` | `WifiSecurity[]` | 此 AP 支援的安全型態（可能多個）。 | v1 起 |
| `rssi` | `int` | 原始 RSSI（dBm，負值）。 | v1 起 |
| `signalLevel` | `int` | 正規化訊號格數 0-4，直接可畫 UI。 | v1 起 |
| `frequencyMhz` | `int` | 頻率（MHz）。 | v1 起 |
| `band` | `@nullable String` | "2.4GHz" \| "5GHz" \| "6GHz" \| ""。 | v1 起 |
| `connected` | `boolean` | 這個 SSID 是否為目前已連線的站台。 | v1 起 |
| `saved` | `boolean` | 是否已存過（曾成功連線 / 有保存的憑證）。 | v1 起 |

### WifiState

`com.coreedgelab.cel.net.WifiState` · 模組 `cel-net` · v1 起

Wi-Fi station 當下狀態。

**欄位**

| 欄位 | 型別 | 說明 | |
|---|---|---|---|
| `enabled` | `boolean` | 總開關 | v1 起 |
| `phase` | `WifiConnectPhase` | 連線階段。 | v1 起 |
| `failure` | `WifiFailure` | phase != FAILED 時為 NONE | v1 起 |
| `ssid` | `@nullable String` | 目前（或最後嘗試）的 SSID | v1 起 |
| `rssi` | `int` | RSSI（dBm）。 | v1 起 |
| `signalLevel` | `int` | 0-4 | v1 起 |
| `linkMbps` | `int` | 連線速率（Mbps）。 | v1 起 |
| `ipv4` | `@nullable String` | IPv4 位址。 | v1 起 |

### WifiStationConfig

`com.coreedgelab.cel.net.WifiStationConfig` · 模組 `cel-net` · v1 起

連線到指定 Wi-Fi 站台（設定 + 動作合一：傳進來就是「連這個」）。

**欄位**

| 欄位 | 型別 | 說明 | |
|---|---|---|---|
| `ssid` | `String` | 網路名稱。 | v1 起 |
| `passphrase` | `@nullable String` | OPEN 時可為 null。寫入用；讀回一律不回傳。 | v1 起 |
| `security` | `WifiSecurity` | 目標安全型態。UNKNOWN 由平台依掃描結果決定（建議）。第 1 版不支援 EAP，傳 EAP 會回 STATUS_UNSUPPORTED。 | v1 起 |
| `hidden` | `boolean` | 隱藏 SSID（不廣播 beacon）的站台，需明講否則掃不到。 | v1 起 |
| `persist` | `boolean` | 連上後是否設為開機自動連（存進保存清單）。預設 true。 | v1 起 |

## 列舉

### LinkType

`com.coreedgelab.cel.net.LinkType` · 模組 `cel-net` · v1 起

邏輯鏈路角色。實體介面由平台對應，客戶不需要知道。

**值** (`int`)

| 名稱 | 值 | 說明 |
|---|---|---|
| `UNKNOWN` | 0 | 未知／沒有。 |
| `ETHERNET` | 1 | 乙太網路。 |
| `WIFI` | 2 | station（連別人的 AP） |
| `CELLULAR` | 3 | 行動網路。 |
| `SOFTAP` | 4 | 本機當 AP |
| `TUNNEL` | 5 | 維運隧道（VPN 類）；客戶通常不需要，列出是為了狀態完整 |

### RecoveryRung

`com.coreedgelab.cel.net.RecoveryRung` · 模組 `cel-net` · v1 起

連線自癒階梯的級別（邏輯命名：對外是「做到哪一級」）。

**值** (`int`)

| 名稱 | 值 | 說明 |
|---|---|---|
| `NONE` | 0 | 連線正常，階梯歸零 |
| `TUNNEL_REASSERT` | 1 | 最輕：重新宣告管理通道 |
| `TUNNEL_RESTART` | 2 | 重啟維運通道。 |
| `NET_REASSERT` | 3 | 保守的網路重新套用（不動 modem） |
| `RADIO_CYCLE` | 4 | modem radio 關再開 |
| `SIM_CYCLE` | 5 | SIM 斷電再上電 |
| `MODEM_REBOOT` | 6 | modem 重開 |
| `DEVICE_REBOOT` | 7 | 整機重開 |
| `STUCK` | 8 | 階梯用盡仍未恢復 → 停手，等人 |

### SimState

`com.coreedgelab.cel.net.SimState` · 模組 `cel-net` · v1 起

SIM 卡狀態（對應 TelephonyManager.SIM_STATE_*，邏輯命名）。

**值** (`int`)

| 名稱 | 值 | 說明 |
|---|---|---|
| `UNKNOWN` | 0 | 未知。 |
| `ABSENT` | 1 | 沒插卡 |
| `PIN_REQUIRED` | 2 | 需要 PIN。 |
| `PUK_REQUIRED` | 3 | 需要 PUK。 |
| `NETWORK_LOCKED` | 4 | 網路鎖。 |
| `READY` | 5 | 就緒。 |
| `NOT_READY` | 6 | 卡在，但還沒初始化完（開機時可能出現） |
| `PERM_DISABLED` | 7 | 永久停用。 |
| `CARD_IO_ERROR` | 8 | 讀卡失敗——可能原因包括卡座接觸不良或震動 |
| `CARD_RESTRICTED` | 9 | 卡片受限。 |

### WifiConnectPhase

`com.coreedgelab.cel.net.WifiConnectPhase` · 模組 `cel-net` · v1 起

Wi-Fi 連線狀態機。

**值** (`int`)

| 名稱 | 值 | 說明 |
|---|---|---|
| `DISABLED` | 0 | Wi-Fi 總開關關閉 |
| `IDLE` | 1 | 開著但沒在連 |
| `SCANNING` | 2 | 掃描中。 |
| `CONNECTING` | 3 | 關聯中 |
| `AUTHENTICATING` | 4 | 認證中。 |
| `OBTAINING_IP` | 5 | DHCP |
| `CONNECTED` | 6 | 已連線。 |
| `FAILED` | 7 | 見 WifiState.failure |

### WifiFailure

`com.coreedgelab.cel.net.WifiFailure` · 模組 `cel-net` · v1 起

連線失敗的原因。能分辨「密碼錯」與「連不上」；Android 只短暫回報一次，平台替你保留。

**值** (`int`)

| 名稱 | 值 | 說明 |
|---|---|---|
| `NONE` | 0 | 沒有失敗。 |
| `WRONG_PASSWORD` | 1 | ERROR_AUTH_FAILURE_WRONG_PSWD |
| `AUTH_TIMEOUT` | 2 | ERROR_AUTH_FAILURE_TIMEOUT |
| `EAP_FAILURE` | 3 | ERROR_AUTH_FAILURE_EAP_FAILURE |
| `SSID_NOT_FOUND` | 4 | 掃不到目標（關機/超出範圍/SSID 打錯） |
| `ASSOC_REJECTED` | 5 | AP 拒絕關聯（MAC 過濾 / 連線數滿） |
| `DHCP_FAILED` | 6 | 關聯成功但拿不到 IP |
| `UNKNOWN` | 7 | 其他原因。 |

### WifiSecurity

`com.coreedgelab.cel.net.WifiSecurity` · 模組 `cel-net` · v1 起

Wi-Fi 安全型態。一個 AP 可能同時支援多種（例：WPA2/WPA3 transition）。

**值** (`int`)

| 名稱 | 值 | 說明 |
|---|---|---|
| `UNKNOWN` | 0 | 未知（連線時＝由平台自動判斷）。 |
| `OPEN` | 1 | 開放網路。 |
| `WEP` | 2 | 僅用於辨識既有站台；⛔ 不建議連 |
| `WPA2_PSK` | 3 | WPA2 個人。 |
| `WPA3_SAE` | 4 | WPA3 個人。 |
| `EAP` | 5 | 企業級；v1 不支援連線，只用於標示掃描結果 |
