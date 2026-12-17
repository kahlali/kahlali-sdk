# 5. 用 REST API 自己做 UI

[手冊目錄](../README.md#繁體中文) · [English](../en/05-web-ui.md)

Kahlali 內建的網頁主控台，只是 REST API 的其中一個 client。你可以自己做一個。可以是給現場人員的維運頁、跟產品風格一致的狀態畫面，或嵌進既有網頁工具的面板。這一章說明瀏覽器端需要知道的事。也附一個純 HTML＋JavaScript 的可執行範例：[`examples/web-dashboard`](../../examples/web-dashboard/)。

## 同源，以及為什麼沒有 CORS

來源（origin）指網頁從哪裡來：協定、主機和埠。CORS 是伺服器告訴瀏覽器「別的來源的網頁也可以呼叫我」的機制。裝置 API **不送任何 CORS 標頭**，也不回應 `OPTIONS` 預檢請求。所以從別的來源載入的網頁呼叫它時，瀏覽器會擋下回應。別的來源包括別的主機、別的埠，或 `file://`。這是刻意的。這樣可以避免你剛好打開的任何網頁，拿你的登入狀態操作裝置。

所以網頁與 `/api/v1` 必須來自**同一個來源**：

| 情況 | 做法 |
|---|---|
| 在自己電腦上開發 | 一個小的同源代理。它提供你的網頁，並把 `/api/v1/` 轉給裝置。範例的 `serve.py` 就是這個，只用 Python 標準庫，約 100 行。 |
| 正式環境 | 網頁跟 API 放在同一個來源，或兩者放在同一個反向代理後面。例如用 nginx：`location /api/v1/ { proxy_pass http://127.0.0.1:8080; proxy_buffering off; }`，靜態檔放在 `location /`。`proxy_buffering off` 讓事件串流維持即時。 |
| 不要這樣做 | 關掉瀏覽器的網頁安全機制，或加一個回 `Access-Control-Allow-Origin: *` 的代理。這樣任何網站都能操作裝置。 |

要從另一台電腦連到裝置，先開到主機的 SSH 通道（`ssh -L 8080:127.0.0.1:8080 <主機>`）。再讓代理指向 `http://127.0.0.1:8080`。

## 登入並保持 token 有效

```js
const r = await fetch("/api/v1/auth/login", {
  method: "POST", headers: { "Content-Type": "application/json" },
  body: JSON.stringify({ user, pass }),
});
if (r.status === 401) { /* 帳號或密碼錯：停下來，不要重試 */ }
if (r.status === 429) { /* 被鎖：等 (await r.json()).retry_after 秒 */ }
const { token, expires_in } = await r.json();
// 每個呼叫：headers: { Authorization: "Bearer " + token }
// expires_in 用完之前：帶目前的 token POST /api/v1/auth/refresh → 拿新 token
```

- token 放在記憶體裡，也就是一個變數。不要放 `localStorage`，因為同一來源的任何腳本都讀得到。這樣重新整理頁面就要重新登入。對維運頁來說，這是安全的預設。
- 在 `expires_in` 秒（12 小時）用完前更新。範例提前 10 分鐘更新。遇到 `401`，就回到登入表單。內建主控台不會自動更新：登入 12 小時後，會回到登入頁。
- 給使用你 UI 的人各自的帳號。角色給到夠用就好（見〈[角色](04-rest.md#帳號與角色)〉）。

登入回應也會設一個 cookie，給事件串流用（見下）。它叫 `cel_stream`，是 `HttpOnly`，只限 `/api/v1`。`POST auth/logout` 會作廢 token，並清掉 cookie。

## 讀狀態與即時串流（SSE）

`GET /api/v1/status` 回一次快照。要做即時畫面，請用**事件串流**，不要一直重複查詢：

```http
GET /api/v1/events
Authorization: Bearer <token>
```

這是 [server-sent events](https://html.spec.whatwg.org/multipage/server-sent-events.html) 串流（`text/event-stream`）。伺服器保持連線不斷，從這條連線送出事件。每個事件是一行 `data:`，內容跟 `GET status` 是同一個 JSON 物件。沒有變化時，約每 3 秒一個事件。有變化時，立即送出。瀏覽器裡有兩種讀法：

- **`fetch` 帶 `Authorization` 標頭。** 範例用這個。它永遠使用目前的 token，更新 token 之後也一樣：

  ```js
  const r = await fetch("/api/v1/events", { headers: { Authorization: "Bearer " + token } });
  const reader = r.body.pipeThrough(new TextDecoderStream()).getReader();
  // 逐塊讀；一個事件以空行結尾；把 "data: " 後面的文字 JSON.parse
  ```

- **`EventSource`。** 它不能帶標頭，所以用登入時設的 `cel_stream` cookie 認證。這只在同源時有效。cookie 綁的是那次登入的 token。

裝置重開或網路中斷時，串流會結束。請在幾秒後重連，範例有這樣做。`401` 表示登入已失效。

一個頁面開一條事件串流就好，不要每個元件各開一條。

## 受管應用程式

`GET /api/v1/managed` 列出受管應用程式。內容有套件、是否已安裝、是否在跑，以及拿得到時的程序資訊。`GET /api/v1/apps` 列出使用者裝的應用程式，不含映像內建的，例如預載的範例程式。每一支會列出版本、簽章憑證、是否受管、有沒有啟動器圖示（`launchable`）。它不會說應用程式是否在跑。任何已登入的角色都能讀這兩個。

## 寫入呼叫：角色與錯誤

寫入呼叫是 `POST`、`PUT` 或 `DELETE`。在 UI 放這類按鈕之前：

1. **先看角色。**〈[參考](reference/rest.md)〉列出每個客戶端點能呼叫的角色。`user` 只能改網路設定。（容器版的網路由主機管理，所以這些寫入不論哪個角色都回 `409 managed_by_host`。）維運動作要 `engineer`。鎖定、應用程式、帳號要 `admin`。登入角色用不到的按鈕，要藏起來或停用。`GET /api/v1/whoami` 會告訴你角色。但仍要處理 `403`，因為最後由伺服器決定。
2. **每種錯誤分開處理**（見〈[REST 錯誤](04-rest.md#錯誤)〉）：

   | 回應 | 顯示 |
   |---|---|
   | `403 forbidden (role=…)` | 「你的帳號不能做這件事」 |
   | `403 read_only_locked` | 「設備鎖定中：要修改請在裝置上登入」 |
   | `409 managed_by_host` | 「這項設定由主機管理」（容器版） |
   | `501 not_in_edition` | 把功能藏起來 |
   | `401` | 登入表單 |

3. **優先提供安全的動作。** 範例的按鈕執行**網路測試**（`POST /api/v1/net-test`，主體 `{}`）。它是一次性的檢查：有沒有預設網路？裝置能不能建立連線？它不改任何設定。主體留空時，由裝置選目標。Kahlali 1.0 選的是預設閘道。不查 DNS，也不往網際網路送任何東西。它需要 `engineer` 或 `admin`。用 `user` 帳號會得到 `403 forbidden (role=user)`，範例會把它顯示出來。

## 這裡用到、但還不在客戶契約裡的端點

`GET events`、`GET managed`、`GET apps`、`POST net-test` 是內建主控台在用的端點，Kahlali 1.0 上可以用。但它們還不屬於 `openapi/openapi.json` 那份只增不刪的客戶子集，回應欄位仍可能增減。讀欄位時要保守，不要假設欄位一定在，範例就是這樣寫。更新時，請看 release notes。

## 範例

[`examples/web-dashboard`](../../examples/web-dashboard/) 有三個檔：`index.html`、`app.js` 與 `serve.py`。`app.js` 約 180 行，沒有框架，不用 build。`serve.py` 是同源代理。這個範例會登入、更新 token、顯示裝置、受管應用程式與即時狀態，並執行網路測試。確切指令在它的 README。

所有裝置資料都用 `textContent` 寫進頁面，不用 `innerHTML`。應用程式名稱這類值來自裝置，不能當 HTML 解讀。

---

Android 是 Google LLC 的商標。Kahlali 以 Android 開放原始碼專案（AOSP）為基礎。
