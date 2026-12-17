# 3. AIDL usage

[Guide](../README.md) · [繁體中文](../zh-TW/03-aidl.md)

AIDL is the standard way Android apps call a service in another app. Calls go through binder, the Android mechanism that carries calls between apps. An app first binds to the service, which means it opens a connection to it. Android apps on the device use four such services of the platform:

| Interface | Intent action | What for |
|---|---|---|
| `ICelNetwork` | `com.coreedgelab.cel.net.ICelNetwork` | Network status, connection self-heal state, Wi-Fi scan and connect, network settings |
| `ICelLocation` | `com.coreedgelab.cel.location.ICelLocation` | Location capability, master switch, a one-shot fix. It gives no coordinates: use `LocationManager` for those |
| `ICelDevice` (since 1.1) | `com.coreedgelab.cel.device.ICelDevice` | Restart, device identifiers, clock and time zone, your own managed / locked state. For managed apps only |
| `ICelHealth` (since 1.1) | `com.coreedgelab.cel.health.ICelHealth` | Your app's own state, and asking to become a managed app. For any app |

They all live in the package `com.coreedgelab.celshell`. The [AIDL reference](reference/aidl.md) describes every method, field and value.

## Add the stubs to your app

Your app needs Java classes generated from the AIDL files. These are the stubs: `ICelNetwork`, `ICelNetwork.Stub` and the parcelables (the data types sent over binder). There are two ways to get them, with the same result:

- **The released jar.** Download `cel-api-stubs.jar` from a [release](https://github.com/kahlali/kahlali-sdk/releases), put it in `app/libs/` and add `implementation files('libs/cel-api-stubs.jar')`.
- **Generate them from the frozen AIDL in this repository.** Copy `gradle/cel-api.gradle` and `api/aidl_api/` into your project, with the same relative layout. Add `apply from: '../gradle/cel-api.gradle'` at the end of your module's `build.gradle`. During the build it runs `aidl` from the Android SDK Build-Tools. The [examples](../../examples/) do exactly this.

Use `implementation`, **not** `compileOnly`. The stub and proxy classes must be inside your APK. With `compileOnly`, the app fails at run time with `NoClassDefFoundError`, for example for `ICelNetworkCallback$Stub`.

## Manifest: package visibility

Android 11 and later hide other packages from an app, unless the app declares them. Declare the platform package:

```xml
<manifest …>
    <queries>
        <package android:name="com.coreedgelab.celshell" />
    </queries>
</manifest>
```

No `<uses-permission>` is needed. There is one exception: for `ICelDevice.getImei()` your app itself must hold `READ_PHONE_STATE`.

On Kahlali the platform package runs with the system user ID. Android does not hide such packages, so binding also works there without the entry. We measured this on Android 16. Keep the entry anyway. It is the standard way to declare the dependency, and it costs nothing.

## Bind

```kotlin
val intent = Intent("com.coreedgelab.cel.net.ICelNetwork").setPackage("com.coreedgelab.celshell")
val bound = context.bindService(intent, connection, Context.BIND_AUTO_CREATE)
// bound == false: no Kahlali platform here

val connection = object : ServiceConnection {
    override fun onServiceConnected(name: ComponentName, binder: IBinder) {
        net = ICelNetwork.Stub.asInterface(binder)          // now call it, off the main thread
    }
    override fun onServiceDisconnected(name: ComponentName) {
        net = null    // the platform restarted; Android binds again and calls onServiceConnected
    }
}
```

- Make binder calls on a background thread. They are fast, but they are still calls to another process (IPC).
- The platform can restart, because it is supervised too. `onServiceDisconnected` is followed by a new `onServiceConnected`. Register your callbacks again there.
- Unbind in `onDestroy`, or wherever your component ends.

## Authorisation

The platform decides by looking at the **calling app**: its UID (the user ID Android gives each app) → package → signing certificate. There is no password or token in your app.

| Caller | Result |
|---|---|
| The managed app | Always allowed. But if the allowlist has an entry for it, that entry applies. For example, the deployment config may pin it to its certificate |
| An app on the API allowlist (console **Apps › App permissions › API allowlist**, or `PUT /api/v1/api-clients`) | Allowed. If the entry is `package:SHA-256`, the signing certificate must match |
| Any other app | Read methods throw `SecurityException`. Write methods return `STATUS_DENIED` |

`ICelDevice` is stricter. Only a **managed app** can use it: an allowlist entry alone is not enough. A refusal is always a status, never an exception. See [Device management](#device-management).

`ICelHealth` is open to **any app**, with no allowlist entry. It only ever answers about the calling app. See [Your own state, and asking to be managed](#your-own-state-and-asking-to-be-managed).

`getInterfaceVersion()` and `getInterfaceHash()` need no authorisation. So you can always find out what the device supports.

There are two kinds of "no". Handle each one in your UI:

```kotlin
try {
    val status = net.status                      // read call
    show(status)
} catch (e: SecurityException) {
    showNotAuthorized()                          // Kahlali is here, this app is not allowed: someone must fix the allowlist
}
val r = net.startWifiScan()                      // write call: denial is a status, not an exception
if (r.status == ICelNetwork.STATUS_DENIED) showNotAuthorized()
```

When an entry is not pinned, the platform logs the signing certificate it measured. To pin the entry, copy that value into the allowlist:

```sh
adb logcat -d | grep CelApiGuard
# … put com.example.cel.network:C71577884D93… in the API allowlist …
```

## Versions and degrading gracefully

Interfaces are add-only: things are added, never removed or changed. Each frozen version is kept in `api/aidl_api/<module>/<N>/`. The generated stubs carry `VERSION`, the version you compiled against. The device answers `getInterfaceVersion()` with the version it implements.

```kotlin
val deviceVersion = net.interfaceVersion          // no authorisation needed
if (deviceVersion >= 2) {
    // a method added in version 2 (none exist yet: this is the pattern)
} else {
    // fall back, or hide the feature
}
```

Rules that keep one APK working on every device:

- Call a method only if `getInterfaceVersion()` is at least the version that added it. The [reference](reference/aidl.md) says *since vN* for each one.
- A device **newer** than your stubs is fine, because old methods never change.
- Decide what your UI shows from `getCapabilities()`, never from the device model. Examples are `hasCellular`, `hasGnss` and `hasNetworkProvider`. For location, show the feature only when `ICelLocation.getCapabilities()` reports a provider: `hasGnss` or `hasNetworkProvider`.
- A capability can exist in the interface but not on this device or edition. The two interfaces report this in different ways:
  - **`ICelNetwork`**: write calls return an `ApplyResult`, with `status` and `detail`. A missing capability is `STATUS_UNSUPPORTED` with a `detail`. In the container edition the host manages the network. So every network write returns `STATUS_UNSUPPORTED`, with a detail that starts with `managed_by_host`. Reads still work.
  - **`ICelLocation`**: `setLocationEnabled` and `requestFix` return only an `int` status, with no detail. `setLocationEnabled` returns `STATUS_UNSUPPORTED` when the platform cannot change the location switch (`canControlMasterSwitch` is `false`). In the container edition, `getCapabilities()` reports `hasGnss = false` and `hasNetworkProvider = false`. `requestFix()` still returns `STATUS_PENDING`. With no GPS, the search ends at once, and `onLocationStateChanged` is pushed right away, without a fix.

## Write calls: the contract

Every write method returns a status: `setEthernet`, `setMobile`, `connectWifi`, `startWifiScan`, `ICelLocation.setLocationEnabled` and the rest. `ICelNetwork` methods return it in an `ApplyResult`, together with a `detail`. `ICelLocation` methods return the bare `int`, with no detail:

| Status | Meaning | What your app does |
|---|---|---|
| `STATUS_APPLIED` (0) | Written and read back to match | Done |
| `STATUS_PENDING` (1) | Accepted, but not settled yet. The platform keeps retrying | Wait for the callback (`onConfigSettled`, `onWifiScanResults`, `onWifiStateChanged`, `onLocationStateChanged`). **Do not write a retry loop.** It fights the platform's own retries |
| `STATUS_DENIED` (2) | Not on the allowlist | Show "not authorised" |
| `STATUS_UNSUPPORTED` (3) | Not on this device or edition | Hide the feature |
| `STATUS_INVALID` (4) | Bad parameters | Fix the input |
| `STATUS_ERROR` (5) | Anything else. See `detail` (`ICelNetwork` only) | Report it |

Writes are **idempotent**. Sending the current value again does nothing, and returns `APPLIED`. So you may apply your settings at every start.

### `setEthernet`: a static uplink needs a usable gateway

With `role = "uplink"` and a static `address`, `gateway` is required and must be another address in the subnet given by `address` (for example `192.168.10.1` for `192.168.10.50/24`). Without that, Ethernet would have no default route and the device would lose its internet connection over that cable, so the call is refused before anything is written:

| `detail` starts with | Cause | Fix |
|---|---|---|
| `gateway: gateway_required` | `gateway` is empty | Pass the router's address as `gateway`, or use `address = "dhcp"` |
| `gateway: gateway_not_in_subnet` | `gateway` is outside the subnet of `address`, or equals `address` | Pass the router's address in that subnet, check `address` and its prefix, or use `address = "dhcp"` |

Both come back as `STATUS_INVALID`. A static address without a gateway belongs on `role = "local"`, which never carries internet traffic. The comment on `EthernetConfig.gateway` ("empty means no default route") describes `local`; for `uplink` the rule above applies.

## Callbacks

```kotlin
private val callback = object : ICelNetworkCallback.Stub() {
    override fun getInterfaceVersion() = ICelNetworkCallback.VERSION   // required in every callback Stub
    override fun getInterfaceHash(): String = ICelNetworkCallback.HASH // required in every callback Stub
    override fun onRecoveryStateChanged(status: RecoveryStatus) { /* pause your retries while !healthy */ }
    override fun onStatus(status: NetStatus) {}
    // … the other methods of ICelNetworkCallback
}
net.registerCallback(callback)        // the platform sends onStatus right away
```

- Callbacks are one-way, and they arrive on a binder thread. Post to the main thread before you touch views.
- Enum-typed values, such as `LinkType` and `RecoveryRung`, are plain `int` constants in Java and Kotlin. Compare them with `LinkType.ETHERNET`, `RecoveryRung.STUCK` and so on.
- `onDefaultLinkChanged` is only a notification. Existing sockets do not move to the new network.

## Connection self-healing in your app

When your app cannot reach its server, ask the platform first. Then decide whether to retry harder:

```kotlin
val r = net.recoveryStatus
when {
    r.stuck -> showNeedsService()                 // ladder exhausted: someone has to go to the device
    !r.healthy -> pauseRetriesFor(r)              // the platform is recovering; expect a pause of tens of seconds
    else -> { /* the network is fine: the problem is between your app and its server */ }
}
```

## Location

`ICelLocation` adds two things the standard API leaves out. It tells you *why* there is no network location on this build, for example because there are no Google services. And it can switch the location master switch for your app. Android allows that only to the platform or a Device Owner, the Android role that can manage the whole device. Whether a provider exists and is enabled is also in `LocationManager` (`hasProvider()`, `isProviderEnabled()`). Release images have no network location, which means no location from Wi-Fi or cell towers. GNSS is satellite positioning, such as GPS. Where no GNSS signal is received, for example indoors, there is no position. The platform also takes one fix at boot. It never returns coordinates. Read them with `LocationManager`, so that Android checks your app's own location permission. See [`examples/kotlin-location`](../../examples/kotlin-location/).

## Device management

`ICelDevice` (since 1.1) lets a managed app do a few things that standard Android allows only to a Device Owner, the Android role that can manage the whole device. Android already has these functions. Kahlali has them wired up, so your app does not have to be the Device Owner.

| Method | What it does | Also needs |
|---|---|---|
| `getSelfState()` | Whether you are managed, your role (foreground or background), whether the device is locked | — |
| `getCapabilities()` | Which functions this device offers | — |
| `reboot()` | Restarts the device | — |
| `getSerial()`, `getWifiMac()` | Serial number, factory Wi-Fi MAC | — |
| `getImei(slot)` | IMEI; slots count from 0 | Your app holds `READ_PHONE_STATE` |
| `setTime(epochMs)`, `setTimeZone(id)`, `setAutoTime(on)` | Clock, time zone, automatic time | An API allowlist entry written as `package:SHA-256` |

**Who can use it.** Managed apps only. The platform also compares the signing certificate, so another app with the same package name is refused. It compares with, in this order: the fingerprint in the allowlist, the certificate recorded when the app was installed from the console, the certificate recorded at the first use of this interface. If you change your signing key you get `signature_mismatch`. Put `package:new SHA-256` in the API allowlist and it works again.

```kotlin
val r = device.reboot()
when (r.status) {
    ICelDevice.STATUS_PENDING -> saveAndShowRestarting()       // restarts within seconds
    ICelDevice.STATUS_DENIED -> when (r.reason) {              // branch on reason, never on detail
        ICelDevice.REASON_REBOOT_TOO_SOON,
        ICelDevice.REASON_RECENTLY_BOOTED -> retryAfter(r.retryAfterMs)
        ICelDevice.REASON_UPDATE_IN_PROGRESS -> tryLater()
        else -> showNotAllowed(r.reason)
    }
    ICelDevice.STATUS_UNSUPPORTED -> hideRestartButton()
    else -> report(r.reason, r.detail)
}
```

**Restart limits.** They stop a bug in an app from restarting the device over and over:

- At most one accepted request per hour for the whole device, all apps together. After a restart, one full hour must pass from that start before another request is accepted. Changing the clock does not help.
- Refused during the first 10 minutes after start, during a system update and during a phone call.
- Every request is kept in the console's activity log, refused ones too.

**Time.** While automatic time is on, `setTime` returns `auto_time_on`. Call `setAutoTime(false)` first. The accepted range is from the system's build date to 2037-12-31. The API allowlist is empty by default, so at first no app can change the time. A managed app that is already on the list as `package:SHA-256` can.

**Some devices cannot do everything.** Then the result is `STATUS_UNSUPPORTED` with a reason, never a pretended success:

| Situation | Effect | `reason` |
|---|---|---|
| Container edition | No clock, no automatic time, no Wi-Fi MAC. The host manages these | `managed_by_host` |
| Container edition, or no cellular hardware | No IMEI | `no_modem` |
| Kahlali is not the Device Owner of this device (not the case on standard images) | No restart, no Wi-Fi MAC, no time functions | `not_device_owner` |

On the container edition `reboot()` restarts the Android container, not the host. Start the container with a restart policy such as `--restart unless-stopped`, otherwise it stays stopped. `getSerial()` returns the ID of that installation (`source` is `install_id`).

IMEI, serial number and MAC are personal data in many places. The platform does not write them to its logs, and neither should your app. For a complete example, see [`examples/kotlin-device`](../../examples/kotlin-device/).

## Your own state, and asking to be managed

`ICelHealth` (since 1.1) is for any app on the device, managed or not. It has no package name parameter: the platform takes the caller from binder, so an app can only read about itself and only ask for itself. There is no password or token.

| Method | What it does |
|---|---|
| `getCapabilities()` | Whether this app may read its state and send a request, and why not (`requestLimitedBy`). `wouldAutoApprove` is true when a request would be approved at once. The one-day wait after a refusal is not shown here; `getSelfStatus().request` shows it |
| `getSelfStatus()` | Managed or not; for a managed app also its role, whether the device is locked, and how the platform is restarting it (`supervised`, `stopped`, `coolingDown`, `gaveUp`, `relaunchCount`). Plus the state of its latest request. An app that is not managed sees `false` / `0` in the device and restart fields |
| `requestManaged(req)` | Asks to become a managed app. `req.role` is `ROLE_BACKGROUND` (default) or `ROLE_FOREGROUND` (the app on screen); `req.note` is a short note for the admin, at most 100 characters |

**What happens to a request.**

| Situation | Result |
|---|---|
| The app is on the API allowlist as `package:SHA-256` and the certificate matches | `STATUS_APPLIED auto_approved`: managed at once |
| Any other app | `STATUS_PENDING pending_approval`: an admin approves or refuses it in the console (**Apps**). Read the outcome later with `getSelfStatus()` (`request` is `approved`, `denied`, `expired` or `failed`) |
| Already managed | `STATUS_APPLIED already_managed` |
| A request is already waiting | `STATUS_PENDING` with the same `requestId` (calling again does not add one) |

Approving works the same as an admin adding the app to the managed list. `ROLE_FOREGROUND` replaces the app on screen now. Approving never locks or unlocks the device; only an admin can do that. An entry written without the certificate (`package` alone) does not approve automatically.

**Limits.** A request that waits a day expires. After an admin refuses, the same app cannot ask again for a day (`recently_denied`). One request per app per 10 seconds (`rate_limited`); at most 10 waiting on a device (`queue_full`). The deployment config can turn requests off (`requests_off`). Shared-UID apps and system apps cannot ask (`shared_uid`, `system_caller`). If your signing certificate changes after you asked, or the app is removed, approving does not take effect (`failed`, with `signature_changed` or `not_installed`). `retryAfterMs` tells you how long to wait.

```kotlin
val r = health.requestManaged(ManagedRequest().apply { role = ICelHealth.ROLE_BACKGROUND; note = "Scanner bridge" })
when (r.status) {
    ICelHealth.STATUS_APPLIED -> startWork()                   // managed now
    ICelHealth.STATUS_PENDING -> showWaitingForAdmin()         // check getSelfStatus().request later
    ICelHealth.STATUS_DENIED -> retryAfter(r.retryAfterMs, r.reason)
    else -> report(r.reason, r.detail)
}
```

Every request, approval, refusal and expiry is kept in the console's activity log. Your note is shown to the admin but not written to the log. For a complete example, see [`examples/kotlin-health`](../../examples/kotlin-health/).

## On an ordinary phone or the emulator

`bindService()` returns `false` there. Keep your app working anyway. The [Kahlali SDK Samples](https://github.com/kahlali/kahlali-sample) shows a simulator that implements the same `ICelXxx.Stub` interfaces. So the screen code is written once, and the badge says "Simulated".

---

Android is a trademark of Google LLC. Kahlali is based on the Android Open Source Project (AOSP).
