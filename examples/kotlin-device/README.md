# kotlin-device

English · [繁體中文](#繁體中文)

A minimal Android app that binds `ICelDevice`: it reads its own managed / locked state and the device identifiers, and has buttons for automatic time, the clock, the time zone and a restart. Output goes to the screen and to logcat with the tag `CelExample`. Source: [`MainActivity.kt`](app/src/main/java/com/example/cel/device/MainActivity.kt) (one file, no AndroidX).

These are functions standard Android gives to a Device Owner. Kahlali has them wired up, so your app does not have to be the Device Owner.

## Requirements

- JDK 17 or later; Android SDK Platform 36 and Build-Tools 36.0.0 (Android Studio installs both; no NDK). Set `ANDROID_HOME` to the SDK, or `sdk.dir` in `local.properties`.
- A Kahlali 1.1 or later device, connected with adb (`adb devices` shows it).
- This repository: the build generates the stubs from `../../api/aidl_api/`.

## Build, install, run

```sh
./gradlew :app:assembleDebug
adb install -r app/build/outputs/apk/debug/app-debug.apk
adb logcat -c
adb shell am start -S -n com.example.cel.device/.MainActivity
adb logcat -d -s CelExample
```

The first run prints `NOT AUTHORIZED (not_managed)`. `ICelDevice` is for **managed apps** only: add `com.example.cel.device` as a managed app in the console (**Apps**), then run the last three commands again. An API allowlist entry alone is not enough here.

Two functions need one more step:

- **IMEI**: your app itself needs the phone permission: `adb shell pm grant com.example.cel.device android.permission.READ_PHONE_STATE`.
- **Clock, time zone, automatic time**: add the app to the API allowlist **with its certificate fingerprint** (`com.example.cel.device:SHA256`). Without it the result is `DENIED not_in_allowlist` or `DENIED not_pinned`.

**Restart the device** really restarts it. It is accepted at most once per hour and not during the first 10 minutes after start. On the container edition it restarts the Android container, not the host.

## 繁體中文

綁定 `ICelDevice` 的最小 Android 應用程式：讀自己的受管／鎖定狀態與裝置識別碼，並有自動校時、時鐘、時區、重新開機的按鈕。畫面與 logcat（tag `CelExample`）都會顯示結果。原始碼只有 [`MainActivity.kt`](app/src/main/java/com/example/cel/device/MainActivity.kt) 一個檔，不用 AndroidX。

這些是標準 Android 給 Device Owner 的功能，Kahlali 已經接好，你的應用程式不必自己當 Device Owner。

需要：JDK 17 以上、Android SDK Platform 36 與 Build-Tools 36.0.0（Android Studio 會裝；不需要 NDK），設定 `ANDROID_HOME` 或 `local.properties` 的 `sdk.dir`；用 adb 連上的 Kahlali 1.1 以上裝置；本 repo（build 時從 `../../api/aidl_api/` 產生 stub）。

指令同上。第一次執行會印 `NOT AUTHORIZED (not_managed)`：`ICelDevice` 只給**受管應用程式**，請在主控台的**應用**把 `com.example.cel.device` 設為受管，再執行最後三行。只加進 API 允許清單不夠。

有兩類功能要多一步：

- **IMEI**：你的應用程式自己要有電話權限：`adb shell pm grant com.example.cel.device android.permission.READ_PHONE_STATE`。
- **時鐘、時區、自動校時**：把應用程式加進 API 允許清單，而且要**附憑證指紋**（`com.example.cel.device:SHA256`）。沒有的話會回 `DENIED not_in_allowlist` 或 `DENIED not_pinned`。

**重新開機**的按鈕會真的重開。每小時最多接受一次，開機 10 分鐘內不接受。容器版重開的是 Android 容器，不是主機。
