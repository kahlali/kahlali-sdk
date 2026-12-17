# kotlin-health

English · [繁體中文](#繁體中文)

A minimal Android app that binds `ICelHealth`: it reads its own state (managed or not, how it runs, whether it is being restarted) and can ask to become a managed app. Output goes to the screen and to logcat with the tag `CelExample`. Source: [`MainActivity.kt`](app/src/main/java/com/example/cel/health/MainActivity.kt) (one file, no AndroidX).

Any app can use `ICelHealth`, managed or not. It only ever answers about the app that calls it: the platform knows which app is calling, so there is nothing to sign in with and no package name to pass.

## Requirements

- JDK 17 or later; Android SDK Platform 36 and Build-Tools 36.0.0 (Android Studio installs both; no NDK). Set `ANDROID_HOME` to the SDK, or `sdk.dir` in `local.properties`.
- A Kahlali 1.1 or later device, connected with adb (`adb devices` shows it).
- This repository: the build generates the stubs from `../../api/aidl_api/`.

## Build, install, run

```sh
./gradlew :app:assembleDebug
adb install -r app/build/outputs/apk/debug/app-debug.apk
adb logcat -c
adb shell am start -S -n com.example.cel.health/.MainActivity
adb logcat -d -s CelExample
```

The first run prints `managed=false` and `request: none`. Press **Ask to be managed (background)** (or start it with `--es action request_bg` added to the `am start` line):

- `PENDING pending_approval`: the request waits in the console (**Apps**, card *Apps asking to be managed*). An admin approves or refuses it. Press **Read again** to see the result.
- `APPLIED auto_approved`: the app is on the API allowlist **with its certificate fingerprint** (`com.example.cel.health:SHA256`), so it became a managed app right away.
- `DENIED`: see `reason`. For example `recently_denied` (an admin refused it in the last day) or `rate_limited` (one request per 10 seconds); `retryAfterMs` says how long to wait.

**Ask to be managed (on screen)** asks to be the app on screen. If approved, it replaces the app on screen now. Approving never locks or unlocks the device.

To try several apps at once, build the same example under other package names: `./gradlew :app:assembleDebug -PappId=com.example.cel.health.two`.

## 繁體中文

綁定 `ICelHealth` 的最小 Android 應用程式：讀自己的狀態（是不是受管、怎麼執行、有沒有被重新啟動），也可以申請成為受管應用程式。畫面與 logcat（tag `CelExample`）都會顯示結果。原始碼只有 [`MainActivity.kt`](app/src/main/java/com/example/cel/health/MainActivity.kt) 一個檔，不用 AndroidX。

任何應用程式都能用 `ICelHealth`，不管是不是受管。它只回答呼叫它的那支應用程式自己的事：平台知道是哪支應用程式在呼叫，所以不用登入，也不用傳套件名。

需要：JDK 17 以上、Android SDK Platform 36 與 Build-Tools 36.0.0（Android Studio 會裝；不需要 NDK），設定 `ANDROID_HOME` 或 `local.properties` 的 `sdk.dir`；用 adb 連上的 Kahlali 1.1 以上裝置；本 repo（build 時從 `../../api/aidl_api/` 產生 stub）。

指令同上。第一次執行會印 `managed=false`、`request: none`。按 **Ask to be managed (background)**（或在 `am start` 那行加 `--es action request_bg`）：

- `PENDING pending_approval`：申請在主控台等著（**應用**的「想成為受管的應用程式」卡），由管理員核准或拒絕。按 **Read again** 看結果。
- `APPLIED auto_approved`：這支應用程式在 API 允許清單上，而且**附了憑證指紋**（`com.example.cel.health:SHA256`），所以直接成為受管應用程式。
- `DENIED`：看 `reason`。例如 `recently_denied`（一天內被管理員拒絕過）、`rate_limited`（10 秒內只能申請一次）；`retryAfterMs` 是還要等多久。

**Ask to be managed (on screen)** 是申請在畫面上執行。核准後會換掉現在畫面上的應用程式。核准不會鎖定或解除鎖定裝置。

想同時試好幾支，可以用別的套件名 build 同一個範例：`./gradlew :app:assembleDebug -PappId=com.example.cel.health.two`。
