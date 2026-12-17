# 1. Concepts

[Guide](../README.md) · [繁體中文](../zh-TW/01-concepts.md)

Kahlali is based on the Android Open Source Project (AOSP). It is built for single-purpose devices. When an app you manage crashes or hangs, Kahlali gets it running again automatically, and you can manage one app or several. This chapter explains the few ideas that the APIs are built around. Crashes and ANRs are handled without any code in your app. A hang that Android does not detect is not seen by the platform, for example a background worker thread that has stopped while the screen still responds. A Python app built with the porting kit can report that it is alive with `cel_port.alive()`. A native Android app has no interface for this in 1.0.x. The APIs let your app *see* these mechanisms and react sensibly.

## The managed app

A **managed app** is an app the device exists for. An administrator chooses it, and there can be one or several. A system component called Kahlali Guard supervises each one. Its internal name is CelShell, and its package is `com.coreedgelab.celshell`. We call it "the platform" in this guide. The cel or Cel in API, property and package names, such as `ICelNetwork` or `ro.cel.api.clients`, refers to this platform, not to another product.

- If the app crashes or hangs, the platform starts it again. A hang is an ANR ("Application Not Responding"): Android has decided that the app is not responding. Restarts use back-off and cool-down: the platform waits longer before each restart, and after too many failures in a row it pauses for a while. So the app does not end up in a tight restart loop. Being ended by a signal counts as a crash. While the device is locked, the app is also started again when it is killed for any other reason. While unlocked, it stays closed when someone closes or force-stops it, or when the system ends it to free memory.
- **Do not let your app restart itself.** That means no self-restart, and no alarm or watchdog that opens it again. While locked, every time the app's process ends, the platform counts one failure: a crash, a kill and the app ending itself all count. Only two cases do not count: an app update, and a deliberate stop by an administrator. After repeated failures, the platform waits before opening the app again (back-off and cool-down), and it can restart Android ([defaults](https://github.com/kahlali/kahlali-container/blob/main/docs/defaults.md)). Unlocked, with the default setting, only a crash, an ANR or being ended by a signal counts. To restart while locked, end the process once (or let it crash), and let Kahlali open it again. Do not open it again yourself. Unlocked, a normal exit is not brought back; a crash is.
- A **deliberate stop** is when an administrator calls `POST /api/v1/managed/stop`. The platform respects it and does not undo it, also across restarts. The app stays stopped until an administrator resumes it, with the web console's **Resume** button or `POST /api/v1/managed/resume`.
- The managed app can call the AIDL interfaces without an entry in the API allowlist. The exception: if the list already has an entry for it, that entry applies, and a signature-bound entry must match. REST always needs an account sign-in (see [caller identity](#caller-identity-and-the-api-allowlist)).

**One or several.** With several managed apps, at most one is the *foreground* managed app. By default it is the first in the list. It is the one kept on screen, the device locks to it, and maintenance mode stops it. The others are *background* managed apps. They are supervised the same way: crashes, back-off and cool-down count the same. But Kahlali starts them without opening a screen, never brings them to the front, and keeps them running during maintenance. `GET /api/v1/managed` returns them as `foreground` and `background[]` ([REST usage](04-rest.md#common-tasks)). We checked the background role on the container edition with test apps, on a pre-release `-user` image on [RUBIK Pi 3](https://www.rubikpi.ai/). Elsewhere in this guide, *the managed app* means the foreground one.

An administrator chooses the managed app in the web console (**Apps › Managed app**), or uploads an APK there. Your app does not need to register itself. Registration through an API is planned; see [Coming soon](08-coming-soon.md).

## Lock mode: locked and unlocked

| | Unlocked (where a new device starts) | Locked |
|---|---|---|
| Screen | A regular Android home screen. Any app can be opened | Only the managed app (kiosk: the screen shows nothing else) |
| Supervision of the managed app | Opened once at each start. Brought back after a crash or ANR. Not brought back when someone closes or force-stops it, or when the system ends it to free memory. Not pulled back to the foreground if someone leaves it | Kept in the foreground, except while the read-only console is open, or while another app opened by the managed app is in front. Brought back after a crash or ANR or when it is killed, with back-off and cool-down |

In the container edition, finishing the setup wizard locks the device once, to a full-screen web page; an administrator then replaces the page with your app ([what you see](https://github.com/kahlali/kahlali-container/blob/main/README.md#what-you-see-when-the-device-is-locked)). Only an administrator can switch between them. Your app behaves the same in both, so do not depend on being locked. While locked, the **Home** key shows a read-only console. Any change needs a sign-in.

## Maintenance mode

A technician on site can take a locked device out of the kiosk for a while. This is **maintenance mode**. It needs a local account (administrator or engineer), signed in on the device screen. On the container image, tap the top-right corner of the device screen 5 times within 3 seconds, and the sign-in screen opens. This is on by default. The settings, and how to turn it off, are in the container's [Default settings](https://github.com/kahlali/kahlali-container/blob/main/docs/defaults.md#android-confirmations-maintenance-and-the-lock-hint).

During maintenance, the managed app is stopped and is *not* brought back automatically. When maintenance ends, it is started again. Maintenance also ends by itself, and the device locks again, after 30 minutes with no input on the device screen and no changes from the console. A countdown shows first. The setting is `maint_idle_min`. `GET /api/v1/status` reports `"maint": true|false`.

What this means for your app: being stopped during maintenance is expected. It is not a crash. Save your state the normal Android way (`onPause`, `onStop`), so that your app can pick up where it left off when maintenance ends.

## Self-healing

There are two kinds, and they are independent:

1. **App self-healing** is the supervision of the managed app described above. There is nothing to call. Your app can read its own exit history with the standard `ActivityManager.getHistoricalProcessExitReasons()`. The [Kahlali SDK Samples](https://github.com/kahlali/kahlali-sample) shows how.
2. **Connection self-healing** works on devices where Kahlali manages the network. When the outside connection is lost, the platform runs a recovery ladder: a list of steps, tried in order. It re-applies settings, power-cycles the radio or SIM, and so on, up to a device restart, with a limit. Apps can **read** its state with `ICelNetwork.getRecoveryStatus()` and the `onRecoveryStateChanged` callback. While it runs, apps should pause their own retries. Apps cannot trigger a step, because those steps cut the connection for tens of seconds.

In the container edition the host manages the network, so the connection ladder does not run there. Because the ladder does not run, `getRecoveryStatus()` always reports a healthy connection with no step in progress. The value does not follow the host's connection: it stays healthy even when the host loses its network.

## Runtime permissions

Android asks the person at the screen before an app may use some features, such as the camera or location. These are runtime permissions. Nobody is at the device to tap "Allow", so Kahlali answers these requests itself. It does this through the standard Android Device Owner permission policy. Device Owner is the Android role that can manage the whole device. There is one per device, and on Kahlali, Kahlali holds it.

- **The managed app** gets every dangerous permission it declares in its manifest. Dangerous permissions are the ones Android normally asks the user to approve in a dialog, such as camera or location. The platform grants them, and Settings shows "managed by your organisation". Do not rely on `requestPermissions()` dialogs. Declare what you need.
- **Other apps** are denied by default. In the community edition this applies while the device is locked. After unlocking, Android behaves normally and asks the person at the screen. In the integrated version it applies all the time. An administrator can allow specific apps with the parameter `perm_allow`, or with `perm_localnet_allow` for local network access only.
- **Android 17, target SDK 37 — local network access.** Some apps connect to addresses on the local network: private IPv4 ranges, link-local, multicast or broadcast. Examples are an IP camera, a PLC over Modbus TCP, an MQTT broker on the LAN, or UDP discovery. These apps need `android.permission.ACCESS_LOCAL_NETWORK`. Declare it in your manifest. As the managed app, your app then gets it automatically. **Without it, TCP connections time out instead of failing with a permission error.** UDP sends fail with `EPERM`. This looks as if the device were offline. Incoming connections from the LAN to a socket your app listens on are blocked the same way. These are not affected: `127.0.0.1` (including the Kahlali REST API), AIDL calls, internet addresses and DNS. Apps with target SDK 36 or lower, and devices on Android 16, are not affected.

The platform records every decision it makes on behalf of a user: permissions, USB, VPN, debugging keys and crash dialogs. An administrator can export the record with `GET /api/v1/managed/supervisor/decisions`.

## Caller identity and the API allowlist

The Kahlali AIDL APIs check **who is calling**. They do not ask for a secret. The REST API is different: you exchange a user name and password for a token, as described below.

- **AIDL** is the standard way Android apps call a service in another app. Here the platform looks at the calling app's UID → package name → signing certificate. (The UID is the user ID that Android gives each app.) Your app holds no password or token. The managed app does not need to be on the list (see the first point below). Other apps must be on the **API allowlist**. An administrator sets it in the console (**Apps › App permissions › API allowlist**) or with `PUT /api/v1/api-clients`. An entry is a package name. It can also be pinned to the app's signing certificate, as `package:SHA-256`. When an entry is not pinned, the platform logs the SHA-256 it measured, so you can copy it.
  - The managed app is allowed without an entry. If the list does have an entry for it, that entry applies. If the entry is pinned, the app's certificate must match, or the call is denied. If it is not pinned, the call is allowed. For example, the deployment config may pin the managed app to its certificate.
  - A list written from the console or with `PUT /api/v1/api-clients` can be up to 4000 characters long. That is enough for about 40 entries pinned to a SHA-256 (each is the package name, `:` and 64 hex digits). The deployment config can also set a list: the `ro.cel.api.clients` property, set when the image is built. While a list written on site is set, it is used instead of the deployment one. Writing an empty list goes back to the deployment one.
- **REST**: you exchange a user name and password for a Bearer token. The token is valid 12 hours and can be renewed. On Android it also ends when Android restarts. Each account has a **role** that decides what it may do. Give your program its own account; do not share the administrator account. See [REST usage](04-rest.md#accounts-and-roles).

A call that is not allowed always fails in a way you can see. AIDL read methods throw `SecurityException`, AIDL write methods return `STATUS_DENIED`, and REST returns HTTP 401 or 403.

## Community edition and integrated version

| | Community edition (this SDK, container preview) | Integrated version |
|---|---|---|
| Where it runs | An Android 16 container on RUBIK Pi 3 or [Raspberry Pi 5](https://www.raspberrypi.com/products/raspberry-pi-5/) (on boards, for demonstration and trial), or on an x86_64 PC or a Mac with Apple silicon for a trial (see [kahlali-container](https://github.com/kahlali/kahlali-container)) | Built for a specific device, under an agreement |
| Interfaces | `ICelNetwork`, `ICelLocation`, `ICelDevice`, the customer REST endpoints | The same interfaces, plus capabilities and interfaces for that device |
| Network | Managed by the host. Network **reads** work. Network **writes** return `STATUS_UNSUPPORTED` (AIDL, detail `managed_by_host`) or HTTP 409 `managed_by_host` (REST) | Managed by Kahlali. Writes are applied and read back |
| Features not in the edition | REST returns HTTP 501 `not_in_edition` | — |

Write your app once against the interfaces. Decide what it shows from `getCapabilities()` and the status codes, never from the device model or the edition name. Then the same APK works on both.

## Versions and compatibility

Interfaces are **add-only**. A frozen AIDL version never changes. New methods and fields arrive in a new version, and `getInterfaceVersion()` tells you which version the device implements. Some REST endpoints are marked as customer endpoints, and some response fields are listed as always present. Those are never removed. See [AIDL usage](03-aidl.md#versions-and-degrading-gracefully).

---

Android is a trademark of Google LLC. Kahlali is based on the Android Open Source Project (AOSP).
