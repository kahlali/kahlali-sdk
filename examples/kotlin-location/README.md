# kotlin-location

English · [繁體中文](#繁體中文)

A minimal Android app that binds `ICelLocation`: it reads the location capability (GNSS, fused, network location) and state, listens for state changes, and shows the status code of a write call. Output goes to the screen and to logcat with the tag `CelExample`. Source: [`MainActivity.kt`](app/src/main/java/com/example/cel/location/MainActivity.kt) (one file, no AndroidX).

## Requirements

- JDK 17 or later; Android SDK Platform 36 and Build-Tools 36.0.0 (Android Studio installs both; no NDK). Set `ANDROID_HOME` to the SDK, or `sdk.dir` in `local.properties`.
- A Kahlali device, for example the Kahlali container on RUBIK Pi, connected with adb (`adb devices` shows it).
- This repository: the build generates the stubs from `../../api/aidl_api/`.

## Build, install, run

```sh
./gradlew :app:assembleDebug
adb install -r app/build/outputs/apk/debug/app-debug.apk
adb logcat -c
adb shell am start -S -n com.example.cel.location/.MainActivity
adb logcat -d -s CelExample
```

The first run prints `NOT AUTHORIZED`: allow the app in the console (**Apps › App permissions › API allowlist**, add `com.example.cel.location`) or make it the managed app, then run the last three commands again. Step by step: [Quick start](../../docs/en/02-quickstart.md).

After it is allowed, on the Kahlali container on RUBIK Pi (values differ):

```text
I CelExample: ICelLocation: device implements v1, this app was built against v1
I CelExample: capabilities: gnss=false fused=true network=false (source none) canControlMasterSwitch=true
I CelExample: no GNSS and no network location: this device cannot find its position, hide location features
I CelExample: state: master switch=true gnss=false network=false satellites used/visible=-1/-1 last fix=never
I CelExample: listening for location state changes
I CelExample: requestFix -> PENDING (result arrives through onLocationStateChanged)
I CelExample: event: master switch=true gnss=false network=false satellites used/visible=-1/-1 last fix=never
```

The container has no GNSS receiver and no network location provider, so this is the expected answer there; on a device with GNSS the capability line and the advice change.

If `adb install` says `INSTALL_FAILED_UPDATE_INCOMPATIBLE`, a copy built on another computer (another debug key) is installed: `adb uninstall com.example.cel.location` first.

## 繁體中文

綁定 `ICelLocation` 的最小 Android 應用程式。畫面與 logcat（tag `CelExample`）都會顯示結果。原始碼只有 [`MainActivity.kt`](app/src/main/java/com/example/cel/location/MainActivity.kt) 一個檔，不用 AndroidX。

需要：JDK 17 以上、Android SDK Platform 36 與 Build-Tools 36.0.0（Android Studio 會裝；不需要 NDK），設定 `ANDROID_HOME` 或 `local.properties` 的 `sdk.dir`；用 adb 連上的 Kahlali 裝置（例如 RUBIK Pi 上的 Kahlali 容器）；本 repo（build 時從 `../../api/aidl_api/` 產生 stub）。

指令同上。第一次執行會印 `NOT AUTHORIZED`：在主控台 **應用 › 應用程式權限 › API 允許清單** 加入 `com.example.cel.location`（或設為受管應用程式），再執行最後三行。逐步說明見〈[快速開始](../../docs/zh-TW/02-quickstart.md)〉。

允許之後，在 RUBIK Pi 的 Kahlali 容器上的輸出如上（數值會不同）。容器沒有 GNSS 接收器也沒有網路定位 provider，所以這是容器上的預期結果；在有 GNSS 的設備上，能力與建議那兩行會不同。`adb install` 出現 `INSTALL_FAILED_UPDATE_INCOMPATIBLE` 表示裝置上是別台電腦 build 的版本（debug 簽章不同），先 `adb uninstall` 再裝。
