# 4. REST usage

[Guide](../README.md) · [繁體中文](../zh-TW/04-rest.md)

The platform serves a local REST API: you send HTTP requests and get JSON back. It is at `/api/v1` on port 8080, on the same server as the web console. Use it from anything that is not an Android app with AIDL stubs. That can be a script on the host, a Linux program, a web page (see [chapter 5](05-web-ui.md)), or an Android app that prefers HTTP.

The contract is [`openapi/openapi.json`](../../openapi/openapi.json). It is an OpenAPI 3.0.3 file with the customer subset of the API. The [REST reference](reference/rest.md) describes each endpoint. The endpoints in it, and the response fields listed as always present, are only added, never removed. Responses may contain more fields. Your code should ignore fields it does not know.

## Where to connect

| From | URL |
|---|---|
| An app inside the Kahlali container | `http://127.0.0.1:8080` |
| The host ([RUBIK Pi 3](https://www.rubikpi.ai/) or [Raspberry Pi 5](https://www.raspberrypi.com/products/raspberry-pi-5/), or the PC or Mac of a trial), set up as in the kahlali-container Quick start (`-p 127.0.0.1:8080:8080`) | `http://127.0.0.1:8080` |
| Another computer | First open an SSH tunnel to the host: `ssh -L 8080:127.0.0.1:8080 <host>`. Then use `http://127.0.0.1:8080` |

The console is plain HTTP, without encryption. Keep it on `127.0.0.1` as in the Quick start, and use an SSH tunnel for remote access. Do not publish port 8080 on a network you do not trust. An Android app that calls `http://127.0.0.1:8080` must allow cleartext HTTP for that address. Do this with a [network security config](https://developer.android.com/privacy-and-security/security-config) that has a `domain-config` for `127.0.0.1`.

`HEAD` works wherever `GET` does. It returns the same status and headers (including `Content-Length`), without a body. This is useful for a health check, such as `curl -I http://127.0.0.1:8080/api/v1/status/summary`. The two event streams (`events`, `metrics/stream`) answer `405` to `HEAD`.

## Sign in

```http
POST /api/v1/auth/login
Content-Type: application/json

{"user": "myapp", "pass": "…"}
```

```json
{"token": "…", "expires_in": 43200, "user": "myapp", "role": "user"}
```

The token is a short-lived key that stands for your sign-in. Send it on every call as `Authorization: Bearer <token>`. Only these calls need no sign-in: `POST auth/login`, `GET status/summary` and `GET capabilities`. Two more are used by the console's sign-in page for its appearance: `GET branding/theme` and `GET branding/asset/{name}`. The console on the device's own screen uses one more, `auth/local`. It works only from inside the device, and it is not for your programs.

If sign-in answers `429`, this address has had too many failed attempts. The body is `{"error": "too many failed attempts", "retry_after": <seconds>}`. Wait that long, or give up if it is long. Never loop on `401`.

Keep the password out of your code, your command line and your environment variables. Read it from a file, or from your platform's secret store. The examples use `CEL_PASS_FILE`, which holds the path to that file.

## Renew the token

A token is valid for `expires_in` seconds (12 hours). On Android, native and container edition, it also ends when Android restarts. That happens after a device restart, a container restart, or a restart of Android inside the container, for example when Kahlali restarts it to recover. Then every token answers `401 unauthorized` and cannot be refreshed. Sign in again. Before a token expires, exchange it for a new one:

```http
POST /api/v1/auth/refresh
Authorization: Bearer <current token>
```

```json
{"token": "<new token>", "expires_in": 43200}
```

Use the new token from then on. A long-running program can renew when, say, less than 10 minutes are left. See `refresh_if_needed()` in [`examples/python-rest`](../../examples/python-rest/). An expired token cannot be refreshed, so sign in again.

The old token keeps working until its own expiry. So a call already on its way with it does not fail. The stream cookie from sign-in (see [chapter 5](05-web-ui.md)) keeps working too. To end the old token sooner, sign out with it. A revoked token cannot be refreshed: refresh answers `401`. A token is revoked when someone signed out with it, or when its account was disabled, deleted or given a new password (see [below](#accounts-and-roles)).

`POST auth/logout` revokes the token on the device and returns 204. After that, the token gets 401.

## Accounts and roles

An administrator creates accounts in the console (**System › Accounts & sign-in**). Each account has one role:

| Role | Reads | Writes | Use it for |
|---|---|---|---|
| `admin` | Everything | Everything: accounts, lock mode, apps, allowlist, … | People who administer the device. Not for programs |
| `engineer` | Everything except accounts, the sign-in lockout, adb keys, the notification log and advanced mode | Maintenance and diagnostics, for example the network test and the managed-app list. Not accounts, lock mode, app installs, the managed app's runtime permissions or special access (such as display over other apps), or the allowlist | Maintenance tools, service UIs |
| `hw` | Most status | Network settings¹ and hardware tests | Hardware test tools |
| `user` | Most status (not accounts, audit log or allowlist) | Network settings¹ only | **Your app or script** |

¹ In the container edition the host manages the network. So these writes answer `409 managed_by_host` for every role, `admin` included: `eth`, `wifi` and the rest of the Wi-Fi and Ethernet settings. The hotspot (`wifi/ap…`) and mobile data (`mobile…`) are not in the container edition, and answer `501 not_in_edition`. Private DNS (`private-dns`) is not one of these network settings. It needs `admin` or `engineer`. The console shows its network pages only to `admin` and `engineer`.

Each operation in the [REST reference](reference/rest.md) lists the roles that may call it. Give each program its own `user` account. Then you can revoke it without touching anyone else.

Disabling or deleting an account, or giving it a new password, ends the sessions it already has. A new role does not. The ended tokens then get `401 unauthorized`, also on `POST auth/refresh`. An event stream already open with one of them closes within a few seconds:

| Change | The account's existing tokens |
|---|---|
| Disable (`PUT users/{user} {"enabled": false}`) | All revoked. Enabling the account again does not bring them back. Sign in again |
| Delete (`DELETE users/{user}`) | All revoked, also if an account with the same name is created later |
| New password, set by an administrator (in the console or `PUT users/{user} {"pass": …}`) | All revoked |
| New password for your own account | The token that sent the change keeps working, so the console stays signed in. All others are revoked |
| New role | Kept. The role is checked on every call, so the new role applies from the next call. This is also true for a lower role |

To take access away from a program, disable its account or give it a new password. Signing out (`POST auth/logout`) revokes only the token it is sent with.

On first boot, `admin` must set a new password before most calls work. Until then, every call returns `403 password_change_required`, except `GET whoami`, `GET setup/state`, `POST auth/refresh`, `POST auth/logout` and changing its own password. The setup wizard covers the password, the license and the wizard's own steps. Until it is finished, other accounts get `403 setup_in_progress`, and `admin` can reach only what the wizard uses. Calls that need the license accepted return `403 license_not_accepted`.

## Common tasks

Each of these is in [`examples/python-rest`](../../examples/python-rest/). Each is also a one-line command in [`examples/curl`](../../examples/curl/).

| Task | Call | What to know |
|---|---|---|
| What can this device do? | `GET capabilities` | `platform` (`android` or `linux`), `features[]`, and `unavailable[]` with `feature`, `reason` (fixed code) and `detail`. Ask once at start-up and hide what is unavailable. Do not guess from the Android version |
| Device status | `GET status`, `GET device`, `GET whoami` | Rely only on the fields the contract lists as always present. Other fields depend on the edition and platform |
| Managed apps: read | `GET managed` | In the customer contract since 1.1, any account. `packages[]` (each with `pkg` and `installed`), `foreground` (a package name, or `null`), `background[]`. Android only (Linux: `404`) |
| Lock mode: read | `GET lock` | In the customer contract since 1.1, any account. `mode` (`locked` or `unlocked`), `transitioning`, `lock_task_state` (whether the screen is really locked to the managed app now: `locked`, `pinned`, `none` or `unknown`), `managed[]`. Android only (Linux: `404`) |
| Managed apps: change | `PUT managed {"pkg": "a.b.c,d.e.f"}` | `admin` or `engineer` account only (`user`: `403`). Every package must already be installed. Otherwise the answer is `400 package not installed: …`, and nothing changes. `{}` or an empty body is rejected with `400` and `reason: missing_pkg`, and nothing changes. To clear the list, send `{"pkg": ""}` explicitly. The whole `pkg` string, commas included, may be at most 91 characters, because it is stored in a system property. That is about three apps with package names of ordinary length. A longer list is rejected with `400` and `reason: too_long`, and nothing changes. To list more apps, use the deployment config instead |
| Managed apps: choose the foreground app | `PUT managed {"foreground": "com.example.app"}` | `admin` or `engineer` account only. By default the first app in the list is the foreground one ([concepts](01-concepts.md#the-managed-app)). This call picks another one from the list (`400` if it is not in the list). `"none"`: no foreground app, and all of them run in the background. `""`: back to the first in the list. You can send it alone or together with `pkg`. Installing the sample app, or `PUT lock` with a `pkg`, also sets this choice. After that, the foreground app is no longer simply the first in the list. Send `""` to go back |
| Wi-Fi: read | `GET wifi` | `sta`, `scan`, `ap`. The hotspot password is never returned. `ap.ap_pass_set` says whether one is set. Linux has no hotspot, so there `ap` is `{}` |
| Sign out | `POST auth/logout` | `204`. The token is revoked on the device |

`GET managed` and `GET lock` are customer endpoints since 1.1: the fields named above stay. Their responses also carry console fields that may change; ignore those. `PUT managed` and `wifi` are console endpoints. They work as described. But they are not in the customer contract (`openapi/openapi.json`), so their response fields may change between releases. Where the customer endpoints cover what you need, use them instead, and AIDL on Android. An app on the device can read its own state, and ask to become a managed app, with [`ICelHealth`](03-aidl.md#your-own-state-and-asking-to-be-managed) instead.

### Other console endpoints

The console uses more endpoints of the same API. Other Kahlali documents mention the ones below. They are console endpoints too. They are not in the customer contract, they are Android only (Linux answers `404`), and their responses may change between releases. The examples do not include a program for them. [`cel.sh`](../../examples/curl/) can send the ones with a JSON body, with an `admin` account.

| Task | Call | What to know |
|---|---|---|
| Lock mode: switch | `PUT lock {"mode": "locked", "confirm": true}` | `admin` only. `confirm` is required (`400` without it). Optional `pkg`: it first makes this installed app the foreground managed app. This sets the [foreground choice](#common-tasks). The previous foreground app leaves the list, and the background managed apps stay. `409` while a switch is in progress, or with `no_managed_app` when there is no managed app to lock to. Unlock with `"mode": "unlocked"` |
| Restriction set | `GET lock/restrictions`, `PUT lock/restrictions {"set": {"adjust_volume": "locked"}, "confirm": true}` | Writing: `admin` only. Values are `off`, `locked`, `always`. `GET` lists the items, their policy and whether they apply on this device. An item with a `forced_by` value is always applied, and the console shows it as fixed. Its `policy` is only the stored setting, and may still say `off`. Read `effective_policy` for the rule in force (`always` for such items), and `active` for whether it is applied right now. Changing such an item answers `409`, and nothing is written. An item with `applicable: false` does not take effect on this device, for example when there is no camera. Setting it to `locked` or `always` answers `409 not_applicable` with `id` and `detail`, and nothing is written. `off` is accepted, and so is the value already stored. So sending the same settings again does not fail while an external camera is unplugged |
| Install an APK | `POST apps/install` | `admin` only. The request body is the APK itself, not JSON. Send it with `Content-Type: application/vnd.android.package-archive` and a `Content-Length`. `?then=lock` makes it the managed app and locks. `?pkg=` is the package name you expect. `409` when the signature differs from the installed version. `413` above the size limit (300 MB by default) |
| Sample app | `GET apps/sample`, `POST apps/sample {"action": "install", "confirm": true}` | Writing: `admin` only. Installing makes it the foreground managed app. This sets the [foreground choice](#common-tasks). `"action": "remove"` takes it off again |
| Stop / resume the managed app | `POST managed/stop`, `POST managed/resume` | `admin` only. A stop is respected until you resume. Optional `pkg` |
| API allowlist | `GET api-clients`, `PUT api-clients {"clients": "com.example.app"}` | Reading: `admin` or `engineer`. Writing: `admin` only. `PUT` replaces the on-site list. An empty string clears it, and the deployment config's list applies again. The on-site list can be up to 4000 characters (`400` if longer), about 40 entries pinned to a SHA-256. The managed app is allowed without an entry. If the list has an entry for it, that entry applies, for example a pinned certificate from the deployment config. See [caller identity](01-concepts.md#caller-identity-and-the-api-allowlist) |
| App kill log | `GET kills` | `admin` or `engineer`. Every app the system ended, with the reason. In the console: **Tools › App kill log** |
| Requests to become managed | `GET managed/requests`, `POST managed/requests {"id": "3fa91c02", "action": "approve", "confirm": true}` | Requests that apps sent with `ICelHealth.requestManaged()`. Reading: `admin` or `engineer`. Approving or refusing (`"action": "deny"`): `admin` only. `404` when the request was already handled or expired. `409` when it was approved but could not take effect (`list_full`, `signature_changed`, `not_installed`). In the console: **Apps** |
| Supervision settings | `GET managed/supervisor`, `PUT managed/supervisor {"set": {"cooldown_after": 5}}` | Writing: `admin` only. All values are checked first. If one is out of range, nothing is written (`400`). Defaults: [Default settings](https://github.com/kahlali/kahlali-container/blob/main/docs/defaults.md) |

### Editions and runtimes

| | Native Android | Container edition | Linux |
|---|---|---|---|
| `capabilities`, `status`, `device`, `whoami`, sign-in | yes | yes | yes |
| `GET managed`, `PUT managed`, and the [other console endpoints](#other-console-endpoints) above | yes (`apps/sample`: no sample app in the integrated version) | yes | `404` |
| `GET wifi` | yes | yes | yes |
| Wi-Fi and other network writes | yes | `409 managed_by_host`. Change it on the host | yes |
| Hotspot (`wifi/ap…`) | integrated version | `501 not_in_edition` | `404` |
| Mobile data and SMS (`mobile…`, `sms…`) | integrated version | `501 not_in_edition` (reads too) | `mobile…` when the device has a modem; `sms…`: `404` |

## Errors

Every error has a JSON body with an `error` string:

```json
{"error": "unauthorized"}
```

| HTTP | `error` | Meaning | What to do |
|---|---|---|---|
| 400 | (text) | Invalid request body or parameter | Fix the request |
| 401 | `unauthorized` | No token, a wrong token, an expired one, one issued before Android last restarted, or a revoked one (signed out, or the account was disabled, deleted or given a new password) | Sign in again. Do not loop |
| 401 | `bad credentials` | Wrong user name or password at sign-in | Stop and report it. Retrying locks you out |
| 403 | `forbidden (role=…)`, `admin only` | The account's role may not do this. `admin only` means only an `admin` account may make this call | Use an account with the right role |
| 403 | `password_change_required`, `setup_in_progress`, `license_not_accepted` | First-time setup is not finished | Finish setup in the console |
| 403 | `read_only_locked` | The on-screen console is read-only while the device is locked | Sign in first, which enters maintenance mode |
| 404 | `no such endpoint` | Not on this platform or version | Check the reference. Treat it as unsupported |
| 405 | `GET only`, `POST only`, … | Wrong method. A write to a path outside `/api/v1/` also answers `405 GET only`, so check the path first | Fix the method or the path |
| 409 | `managed_by_host` | Container edition: the host manages this (network settings) | Change it on the host |
| 409 | `not_applicable` (with `id`, `detail`) | A restriction that does not take effect on this device (for example no camera) was changed to `locked` or `always`. Nothing is written. Sending the value already stored is accepted | Leave it `off`. `GET lock/restrictions` shows `applicable` for each item |
| 429 | `too many failed attempts` (+ `retry_after` seconds) | Too many failed sign-ins from this address | Wait `retry_after` seconds. Fix the password |
| 501 | `not_in_edition` | The feature is not in this edition | Hide the feature |
| 5xx | (text) | Platform error | Retry later, waiting longer each time. Report it if it persists |

Failed sign-ins are limited per address. After 5 failures, the address is locked for 30 seconds. Each further failure doubles the time, up to 15 minutes. One success clears it. There is also a second limit. When addresses other than the device itself fail 30 times in all within 5 minutes, sign-in from all of them is locked for 60 seconds. A program with a wrong password must stop, not retry.

More in [Errors and troubleshooting](06-errors.md).

## Examples

| Example | Language | Shows |
|---|---|---|
| [`examples/python-rest`](../../examples/python-rest/) | Python 3.8+, standard library | Sign in (with `429` handling), status, capabilities, managed apps, Wi-Fi, renew the token, sign out, error handling |
| [`examples/c-rest`](../../examples/c-rest/) | C11 + POSIX sockets | Sign in and read three endpoints, without a JSON library |
| [`examples/curl`](../../examples/curl/) | POSIX shell + curl | Try any endpoint from a terminal. Ready-made commands for the common tasks above |
| [`examples/web-dashboard`](../../examples/web-dashboard/) | HTML + JavaScript | A small UI in the browser (see [chapter 5](05-web-ui.md)) |
| [`shell-api/`](../../shell-api/) | Python, C | The same clients with offline test vectors (`shell-api/tests/run.sh`) |

---

Android is a trademark of Google LLC. Kahlali is based on the Android Open Source Project (AOSP).
