# 7. FAQ

[Guide](../README.md) · [繁體中文](../zh-TW/07-faq.md)

**Do I need this SDK to run my app on Kahlali?**
No. Your app does not need Kahlali-specific code. Once it is the managed app, the platform supervises it. Two things are needed. It must not depend on Google Play services. And its native libraries must match the host: the ABI (the processor type the code is built for) and 16 KB pages. See [Known limitations](https://github.com/kahlali/kahlali-container/blob/main/docs/details.md#known-limitations). The SDK is for apps that want to *see* the platform: network and self-heal state, location capability, device status.

**AIDL or REST?**
For an Android app on the device, use AIDL. It is typed, has event callbacks and needs no password. For everything else, use REST: scripts on the host, Linux programs, web pages. Both read the same platform state.

**Why does my app not need a password for AIDL?**
The platform identifies the calling app by its UID, package name and signing certificate. Android guarantees these. A password would have to be stored in your app, where someone could extract it. The managed app is allowed without being listed (for the exception, see [caller identity](01-concepts.md#caller-identity-and-the-api-allowlist)). Other apps go on the allowlist.

**How do I pin my app's signing certificate?**
Put `your.package:SHA-256` into the API allowlist. The platform logs the certificate it measured, so you can copy it: `adb logcat -d | grep CelApiGuard`.

**Will my app break when Kahlali is updated?**
Not because of these interfaces. They are add-only, so a newer device implements everything your stubs know. Before you call a method newer than version 1, check `getInterfaceVersion()`.

**My app also has to run on ordinary phones. What then?**
`bindService()` returns `false` there. Keep a fallback. The [Kahlali SDK Samples](https://github.com/kahlali/kahlali-sample) has a simulator that implements the same interfaces.

**Can my app restart the modem or trigger self-healing?**
No, by design. Those steps interrupt the connection for tens of seconds. That includes the connection used to service the device. Apps can read the state and react to it.

**Can I manage Kahlali devices with Microsoft Intune or another Android Enterprise EMM?**
Not with Android Enterprise enrolment. EMM and MDM are services that manage devices centrally, from a distance. Android Enterprise enrolment needs Google Play services, and Kahlali has none. Kahlali also already acts as the Device Owner. That is the Android role that can manage the whole device, and there is one per device. So an EMM or MDM that wants to become the Device Owner cannot enrol it today. We have not verified yet how to let an external one take that role. An EMM that accepts AOSP devices does not change that. And Intune's AOSP mode accepts only the [devices it lists](https://learn.microsoft.com/en-us/intune/fundamentals/aosp-supported-devices). If you need central management, [write to us](https://github.com/kahlali/kahlali-container/blob/main/docs/details.md#working-with-us) first about integration.

**Does Kahlali have network (Wi-Fi / cell) location?**
No. AOSP has no network location provider, and Kahlali ships without Google services. So there is only GNSS, which is satellite positioning such as GPS. Where no satellite signal is received, for example indoors, there is no position. `ICelLocation.getCapabilities()` reports this (`hasNetworkProvider = false`). The container edition has no GNSS either.

**Why does `ICelLocation` not give coordinates?**
Coordinates go through the standard `LocationManager`, so that Android checks your app's own location permission. Otherwise the platform would hand out positions to apps that are not allowed to have them.

**Why is the BSSID empty in Wi-Fi scan results?**
For the same reason. A BSSID identifies a Wi-Fi access point, and it can reveal location. It is filled when your app holds `ACCESS_FINE_LOCATION`.

**Where do I find the managed app's crash history?**
In your app, use `ActivityManager.getHistoricalProcessExitReasons()`. On the device, look at the console's app kill log and activity log.

**Can I call the REST API from another computer?**
Yes, through an SSH tunnel to the host. Do not expose port 8080 to a network you do not trust, because the console uses plain HTTP.

**Can I use the REST API from a web page on another site?**
Not directly, because the API sends no CORS headers. Serve the page from the same origin, or through a reverse proxy. See [chapter 5](05-web-ui.md).

**Is there a Java/Kotlin library for the REST API?**
No. It is plain HTTP + JSON. If you like, generate a client from `openapi/openapi.json`.

**What about GPIO, UART, I2C?**
Industrial IO is not part of the community edition. Interfaces for a specific device come with the integrated version.

**Is there a Japanese version of this guide?**
Planned.

---

Android is a trademark of Google LLC. Kahlali is based on the Android Open Source Project (AOSP).
