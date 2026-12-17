# 5. Build your own UI with the REST API

[Guide](../README.md) · [繁體中文](../zh-TW/05-web-ui.md)

The web console that ships with Kahlali is just one client of the REST API. You can build your own. It could be a service page for your field team, a status screen in your product's look, or a panel inside your existing web tool. This chapter covers what a browser client needs. It comes with a working example in plain HTML and JavaScript: [`examples/web-dashboard`](../../examples/web-dashboard/).

## Same origin, and why there is no CORS

An origin is the scheme, host and port a page comes from. CORS is the way a server tells browsers that pages from other origins may call it. The device API sends **no CORS headers**, and it does not answer `OPTIONS` preflight requests. So a page loaded from another origin cannot call it: another host, another port, or `file://`. The browser blocks the response. This is deliberate. It keeps any web page you happen to open from talking to the device with your session.

So the page and `/api/v1` must come from **one origin**:

| Situation | How |
|---|---|
| Development on your computer | A small same-origin proxy. It serves your page and forwards `/api/v1/` to the device. The example's `serve.py` does this, with the Python standard library, in about 100 lines. |
| Production | Serve your page from the same origin as the API, or put both behind one reverse proxy. For example, with nginx: `location /api/v1/ { proxy_pass http://127.0.0.1:8080; proxy_buffering off; }`, and your static files under `location /`. `proxy_buffering off` keeps the event stream live. |
| Do not | Disable web security in the browser, or add a proxy that sends `Access-Control-Allow-Origin: *`. Any site could then use the device. |

To reach the device from another computer, first open an SSH tunnel to the host (`ssh -L 8080:127.0.0.1:8080 <host>`). Then point the proxy at `http://127.0.0.1:8080`.

## Sign in and keep the token fresh

```js
const r = await fetch("/api/v1/auth/login", {
  method: "POST", headers: { "Content-Type": "application/json" },
  body: JSON.stringify({ user, pass }),
});
if (r.status === 401) { /* wrong user name or password: stop, do not retry */ }
if (r.status === 429) { /* locked out: wait (await r.json()).retry_after seconds */ }
const { token, expires_in } = await r.json();
// every call: headers: { Authorization: "Bearer " + token }
// before expires_in runs out: POST /api/v1/auth/refresh with the current token → a new token
```

- Keep the token in memory, in a variable. Do not put it in `localStorage`, because any script on the origin can read it there. A reload then means signing in again. For a service page, that is the safe default.
- Renew it before `expires_in` seconds are over (12 hours). The example renews 10 minutes early. On `401`, show the sign-in form again. The built-in console does not renew: 12 hours after you sign in, it shows its sign-in page again.
- Give the people who use your UI their own accounts. Give each the lowest role that works (see [roles](04-rest.md#accounts-and-roles)).

The sign-in response also sets a cookie for the event stream (below). It is called `cel_stream`, it is `HttpOnly`, and it is limited to `/api/v1`. `POST auth/logout` revokes the token and clears the cookie.

## Read status and follow the live stream (SSE)

`GET /api/v1/status` returns a snapshot. For a live screen, use the **event stream** instead of asking again and again:

```http
GET /api/v1/events
Authorization: Bearer <token>
```

It is a [server-sent event](https://html.spec.whatwg.org/multipage/server-sent-events.html) stream (`text/event-stream`). The server keeps the connection open and sends events down it. Each event is one `data:` line, with the same JSON object as `GET status`. When nothing changes, a new event comes about every 3 seconds. When something changes, one comes right away. There are two ways to read it in a browser:

- **`fetch` with the `Authorization` header.** The example uses this. It always uses the current token, also after a refresh:

  ```js
  const r = await fetch("/api/v1/events", { headers: { Authorization: "Bearer " + token } });
  const reader = r.body.pipeThrough(new TextDecoderStream()).getReader();
  // read chunks; an event ends with a blank line; JSON.parse the text after "data: "
  ```

- **`EventSource`.** It cannot send headers, so it signs in with the `cel_stream` cookie that sign-in set. That works only on the same origin. The cookie belongs to the token of that sign-in.

The stream ends when the device restarts or the network drops. Reconnect after a few seconds, as the example does. A `401` means the session is over.

Open one event stream per page, not one per widget.

## The managed app

`GET /api/v1/managed` lists the managed app(s). It gives the package, whether it is installed and running, and its process details where available. `GET /api/v1/apps` lists the apps installed by users. It leaves out the apps built into the image, such as the preinstalled sample app. For each app it gives the version, the signing certificate, whether it is managed, and whether it has a launcher icon (`launchable`). It does not say whether an app is running. Any signed-in role can read both.

## Write calls: roles and errors

A write call is a `POST`, `PUT` or `DELETE`. Before you put a button for one in your UI:

1. **Check the role.** The [reference](reference/rest.md) lists who may call each customer endpoint. A `user` account may change network settings only. (In the container edition the host manages the network, so those writes answer `409 managed_by_host` for every role.) Maintenance actions need `engineer`. Lock mode, apps and accounts need `admin`. Hide or disable the buttons that the signed-in role cannot use. `GET /api/v1/whoami` tells you the role. Still handle `403`, because the server decides.
2. **Handle each error on its own** (see [REST errors](04-rest.md#errors)):

   | Response | Show |
   |---|---|
   | `403 forbidden (role=…)` | "Your account cannot do this" |
   | `403 read_only_locked` | "Device is locked: sign in on the device to make changes" |
   | `409 managed_by_host` | "The host manages this setting" (container edition) |
   | `501 not_in_edition` | Hide the feature |
   | `401` | The sign-in form |

3. **Prefer safe actions.** The example's button runs the **network test** (`POST /api/v1/net-test` with `{}`). It is a one-off check: is there a default network, and can the device open a connection? It changes no setting. With an empty body, the device chooses the target. In Kahlali 1.0 that is the default gateway. There is no DNS lookup, and nothing is sent to the internet. It needs `engineer` or `admin`. With a `user` account it returns `403 forbidden (role=user)`, and the example shows that.

## Endpoints used here that are not in the customer contract yet

The built-in console uses `GET events`, `GET managed`, `GET apps` and `POST net-test`, and they work on Kahlali 1.0. But they are not yet part of the add-only customer subset in `openapi/openapi.json`. Their responses may still gain or lose fields. Read fields with care, as the example does: do not assume a field is there. Check the release notes when you update.

## The example

[`examples/web-dashboard`](../../examples/web-dashboard/) has three files: `index.html`, `app.js` and `serve.py`. `app.js` is about 180 lines, with no framework and no build step. `serve.py` is the same-origin proxy. The example signs in, renews the token, shows the device, managed-app and live status, and runs the network test. Its README has the exact commands.

All device data is written into the page with `textContent`, never `innerHTML`. Values such as app labels come from the device, and must not be treated as HTML.

---

Android is a trademark of Google LLC. Kahlali is based on the Android Open Source Project (AOSP).
