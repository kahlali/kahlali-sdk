# web-dashboard

English · [繁體中文](#繁體中文)

A small web UI built on the REST API, in plain HTML and JavaScript (no framework, no build step): sign in, renew the token, show device, managed-app and **live** status (server-sent events), and run one safe action, the network test. The background is in [chapter 5 of the guide](../../docs/en/05-web-ui.md).

| File | |
|---|---|
| [`index.html`](index.html) | The page |
| [`app.js`](app.js) | Sign-in, token renewal, the event stream, error handling |
| [`serve.py`](serve.py) | Development server: serves the page and forwards `/api/v1/` to the device, so both share one origin (the device API sends no CORS headers). Python 3.8+, standard library only |

## Run

1. Make the device console reachable at `http://127.0.0.1:8080` on this computer: run this on the RUBIK Pi host, or open a tunnel from your computer: `ssh -N -L 8080:127.0.0.1:8080 <host>`.
2. Start the server:

   ```sh
   python3 serve.py
   ```

   It prints `Dashboard: http://127.0.0.1:8000`. Use `CEL_URL=http://127.0.0.1:18080 python3 serve.py` if the console is elsewhere, `--port 8001` if 8000 is taken.
3. Open `http://127.0.0.1:8000` in a browser and sign in with a console account.

Use an `engineer` account to run the network test; with a `user` account the page shows "Your account's role may not do this (forbidden (role=user))", which is how a write call without permission is meant to look. This sample shows the button to every role on purpose, so that you can see that answer; in your own UI, hide what the signed-in role cannot use (step 1 of [chapter 5](../../docs/en/05-web-ui.md)). The token stays in memory: reloading the page signs you out.

`serve.py` listens on `127.0.0.1` only. For production, serve the files from the same origin as the API or put both behind one reverse proxy (see the guide); do not add `Access-Control-Allow-Origin: *`.

## 繁體中文

用 REST API 做的小網頁 UI，純 HTML＋JavaScript（沒有框架、不用 build）：登入、更新 token、顯示裝置、受管應用程式與**即時**狀態（server-sent events），並執行一個安全的動作：網路測試。背景說明見〈[手冊第 5 章](../../docs/zh-TW/05-web-ui.md)〉。

1. 讓這台電腦的 `http://127.0.0.1:8080` 連得到裝置主控台：在 RUBIK Pi 主機上執行，或從你的電腦開通道 `ssh -N -L 8080:127.0.0.1:8080 <主機>`。
2. 啟動 `python3 serve.py`，會印出 `Dashboard: http://127.0.0.1:8000`。主控台在別處就用 `CEL_URL=… python3 serve.py`，8000 被占用就加 `--port 8001`。
3. 用瀏覽器開 `http://127.0.0.1:8000`，以主控台帳號登入。

網路測試要用 `engineer` 帳號；用 `user` 帳號時頁面會顯示「Your account's role may not do this (forbidden (role=user))」，這就是沒有權限的寫入呼叫該有的樣子。這個範例刻意對每個角色都顯示這顆鈕，好讓你看到這個回應；你自己的 UI 請依登入角色把不能用的藏起來（[第 5 章](../../docs/zh-TW/05-web-ui.md)第 1 步）。token 只放在記憶體：重新整理頁面就會登出。`serve.py` 只聽 `127.0.0.1`。正式環境請讓網頁與 API 同源，或放在同一個反向代理後面（見手冊）；不要加 `Access-Control-Allow-Origin: *`。
