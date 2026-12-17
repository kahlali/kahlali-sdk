# 6. Errors and troubleshooting

[Guide](../README.md) · [繁體中文](../zh-TW/06-errors.md)

This chapter lists what can go wrong, what it means and what to do. Look up the error you see in the tables below.

## AIDL

| What happens | Meaning | What to do |
|---|---|---|
| `bindService()` returns `false` | No Kahlali platform on this device | Check `adb shell pm path com.coreedgelab.celshell`. On a phone or the emulator this is normal. Run your simulated path |
| `onServiceConnected` never called | The platform is still starting, or it refused the binding (`onNullBinding`). The first boot after a new data volume can take minutes | Wait for `adb shell getprop sys.boot_completed` to print `1`. Check `adb logcat -d \| grep CelShell` |
| A read method throws `SecurityException` | The app is not on the API allowlist, or its pinned certificate does not match | Add the package in **Apps › App permissions › API allowlist**. The `CelApiGuard` lines in `adb logcat -d` show the measured SHA-256 |
| A write method returns `STATUS_DENIED` (2) | Same as above. Write methods report a denial as a status | Same as above |
| `ICelNetwork`: `STATUS_UNSUPPORTED` (3), detail starts with `managed_by_host` | Container edition: the host manages the network. Reads still work | Change the setting on the host. Hide the control in your app |
| `ICelNetwork`: `STATUS_UNSUPPORTED` (3), other detail | This device or image does not have the capability | Check `getCapabilities()` before offering the feature |
| `ICelLocation`: `STATUS_UNSUPPORTED` (3) (no detail: location methods return only an `int`) | `setLocationEnabled`: the platform cannot change the location switch (`canControlMasterSwitch` is `false`) | Check `ICelLocation.getCapabilities()` before offering the feature |
| `ICelLocation.requestFix()` returns `STATUS_PENDING` (1) but no fix arrives | No location provider. In the container edition `getCapabilities()` reports `hasGnss = false` and `hasNetworkProvider = false`. The search ends at once, and `onLocationStateChanged` is pushed without a fix | Show location features only when `getCapabilities()` reports `hasGnss` or `hasNetworkProvider` |
| `ICelDevice`: `STATUS_DENIED` (2), `reason` is `not_managed` | This interface is for managed apps only; an allowlist entry is not enough | Make the app managed in the console (**Apps**) |
| `ICelDevice`: `signature_mismatch` | The signing certificate differs from the one on record | If it is your app, put `package:SHA-256` in the API allowlist. The `CelDeviceService` line in `adb logcat -d` has the measured value |
| `ICelDevice`: `not_in_allowlist`, `not_pinned` | Changing the time needs an API allowlist entry with a certificate fingerprint | Add `package:SHA-256` |
| `ICelDevice.reboot()`: `reboot_too_soon`, `recently_booted`, `update_in_progress` | The restart limits | Wait for `retryAfterMs` (when above 0), or until the update is done |
| `ICelHealth.requestManaged()`: `STATUS_PENDING` (1), `pending_approval` | Not an error: an admin decides in the console | Check `getSelfStatus().request` later (`approved`, `denied`, `expired`, `failed`) |
| `ICelHealth.requestManaged()`: `recently_denied`, `rate_limited`, `queue_full` | An admin refused it within the last day; one request per 10 seconds; 10 requests already waiting | Wait for `retryAfterMs` (when above 0), or ask the admin |
| `ICelHealth.requestManaged()`: `requests_off`, `shared_uid`, `system_caller` | Requests are turned off in the deployment config; the app shares its UID with other apps; system apps cannot ask | Ask the admin to add the app in the console |
| `ICelHealth`: `request` is `failed`, `requestReason` `signature_changed`, `not_installed` or `list_full` | It was approved but did not take effect: the certificate changed after asking, the app was removed, or the managed list is full | Ask again with the current build; for `list_full` ask the admin |
| `ICelDevice`: `STATUS_UNSUPPORTED` (3) | Not possible on this device; `reason` says why | Check `ICelDevice.getCapabilities()` before you offer the function |
| `STATUS_PENDING` (1) | Accepted. The platform is still applying it | Wait for the callback. Do not retry in a loop |
| `STATUS_INVALID` (4) | Bad parameters, such as an empty SSID or an unknown preference name | Fix the input. The allowed values are in `getCapabilities()` |
| `STATUS_ERROR` (5) | Anything else | Show `detail`. Report it with the logcat (the Android log) |
| `NoClassDefFoundError: …$Stub` at run time | The stubs were added with `compileOnly` | Use `implementation` |
| Your callback is never called | Not registered after a platform restart | Register again in every `onServiceConnected` |
| A method added in a newer version throws or is missing | The device implements an older interface version | Compare `getInterfaceVersion()` with the *since* version in the reference before calling |
| `DeadObjectException` | The platform restarted during the call | Wait for `onServiceConnected` and call again |
| `RecoveryStatus.healthy == false` | The platform is restoring the connection | Pause your own retries. Show the state |
| `RecoveryStatus.stuck == true` | Self-healing gave up | Show "needs on-site service" |

## REST

| HTTP | `error` | Meaning | What to do |
|---|---|---|---|
| 400 | (text) | Invalid body or parameter | Fix the request |
| 401 | `unauthorized` | No token, a wrong token, an expired one, one issued before Android last restarted, or a revoked one (signed out, or the account was disabled, deleted or given a new password) | Sign in again |
| 401 | `bad credentials` | Wrong user name or password | Stop. Retrying leads to 429 |
| 403 | `forbidden (role=…)`, `admin only` | The account's role may not call this. `admin only` means only an `admin` account may make this call | Use the right role ([roles](04-rest.md#accounts-and-roles)) |
| 403 | `password_change_required` | This account must set a new password first. This happens at the first sign-in, or after a password reset | Sign in to the console and set it |
| 403 | `setup_in_progress`, `license_not_accepted` | First-time setup is not finished | Finish the setup wizard in the console |
| 403 | `read_only_locked` | The on-device console session is read-only while locked | Enter maintenance mode with an account first |
| 404 | `no such endpoint` | Not on this platform, edition or version | Treat as unsupported |
| 405 | `GET only`, `POST only`, … | Wrong HTTP method, or a write to a path outside `/api/v1/` | Fix the method or the path |
| 409 | `managed_by_host` | Container edition: the host manages this | Change it on the host |
| 409 | `not_applicable` (with `id`, `detail`) | `PUT lock/restrictions`: the item does not take effect on this device (for example no camera), and the value differs from the stored one | Leave it `off` |
| 429 | `too many failed attempts`, `retry_after` | Sign-in locked for this address | Wait `retry_after` seconds |
| 501 | `not_in_edition` (with `edition`, `feature`, `reason`) | Not in this edition | Hide the feature |
| 500, 503 | (text) | Platform error | Retry later, waiting longer each time. Report it |
| Connection refused / timeout | The container is not running, port 8080 is not published, or there is no SSH tunnel | Run `docker ps`. Check `-p 127.0.0.1:8080:8080`. Check the tunnel |

### Reason codes and `GET capabilities`

Sometimes a thing cannot be done on this device, edition or Android version. Then the response is `{ok:false, error, reason, detail, min_api?}`:

- `reason` is a fixed code. The [REST reference](reference/rest.md#reason-codes) lists all of them.
- `detail` is a sentence for people to read.
- `min_api` is the Android API level needed, when `reason` is `android_too_old`.

Codes are only added, never renamed or removed. Make your code decide on `reason`, not on the `detail` text. Not every error carries a `reason`. The container edition's `409` for network writes is only `{"error": "managed_by_host"}`. (In `capabilities` the same case has the reason `host_managed`.) So check `error` too.

`GET capabilities` answers the same question for every feature at once, and needs no sign-in. `features` lists what works. `unavailable[]` lists the rest, with `feature`, `reason` and `detail`. Ask once at start-up, and decide what your app offers. Do not guess from the Android version.

| `reason` | HTTP on a single call | Meaning |
|---|---|---|
| `android_too_old` | 501 | This Android version does not have it (`min_api` says which API level is needed) |
| `kernel_missing`, `hal_missing`, `hardware_missing` | 501 | The kernel, vendor HAL or hardware of this device does not support it |
| `container_limited` | 501 | Not available while Android runs in a container |
| `host_managed` | 409 | Android runs in a container and the host manages this |
| `not_in_edition` | 501 | Not included in this edition |
| `policy_disabled`, `not_configured` | 409 | Turned off by the deployment policy, or not set up yet |
| `not_licensed` | 403 | Not enabled in this edition's licence |

## Collecting information for a report

```sh
adb shell getprop ro.build.fingerprint
adb shell dumpsys package com.coreedgelab.celshell | grep versionName
adb logcat -d | grep -E 'CelShell|CelApiGuard|CelExample' > kahlali-log.txt
curl -s http://127.0.0.1:8080/api/v1/status/summary
```

Before you share the log, remove anything you consider private. Never include passwords or tokens.

## Common problems

**My app works on the emulator but says "simulated" on the Kahlali device.** Your app did not find the platform package, or could not bind to it. Check three things:

- `adb shell pm path com.coreedgelab.celshell` prints a path.
- `adb shell getprop sys.boot_completed` prints `1`. If not, the platform may still be starting.
- The intent uses exactly the action and package shown in [AIDL usage](03-aidl.md#bind).

On Kahlali, a missing `<queries>` entry is not the cause. The platform package is visible to every app.

**Network settings do nothing in the container.** This is expected. The container gets its network from the host, and cannot change it. Network reads are real.

**`validated` is true but my server is unreachable.** `validated` only means that the system's own check passed. On networks configured without that check, it is always true. To know whether your server is reachable, connect to it.

**My app is stopped and does not come back.** There are three possible reasons:

- Someone stopped it deliberately (`managed/stop`). The console shows it as stopped on purpose, with a Resume button.
- The device is in maintenance mode (`"maint": true` in `GET status`).
- The device is unlocked, and someone closed or force-stopped the app, or the system ended it to free memory.

In all three cases, the platform deliberately leaves the app stopped. If the app has to come back in the unlocked cases too, lock the device. A deliberate stop always stays in force until it is resumed.

**I get 401 after some hours.** The token expired after 12 hours. Renew it with `POST auth/refresh` before it expires.

**Every program gets 401 after the device or container restarted.** This is expected on Android, native and container edition. A token is valid only until Android restarts. A container restart counts as a restart, and so does Kahlali restarting Android to recover. Sign in again. A long-running program should treat `401` on any call as "sign in once more". If that sign-in fails, it should stop.

**I get 401 although the token has not expired.** It was revoked. Someone signed out with it, or an administrator disabled or deleted the account, or gave it a new password ([Accounts and roles](04-rest.md#accounts-and-roles)). Sign in again with the current password. If sign-in answers `401 bad credentials`, stop and ask the administrator. Do not retry.

## Network

| What happens | Meaning | What to do |
|---|---|---|
| On Android 17, connections to LAN devices time out (UDP: `EPERM`), but `127.0.0.1` and the internet work | Your app targets SDK 37 and does not hold `ACCESS_LOCAL_NETWORK` | Declare `<uses-permission android:name="android.permission.ACCESS_LOCAL_NETWORK"/>`. The managed app gets it automatically. Other apps need `perm_localnet_allow` ([Concepts › Runtime permissions](01-concepts.md#runtime-permissions)) |

---

Android is a trademark of Google LLC. Kahlali is based on the Android Open Source Project (AOSP).
