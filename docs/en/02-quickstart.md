# 2. Quick start: your app reads the network status

[Guide](../README.md) · [繁體中文](../zh-TW/02-quickstart.md)

In this chapter you build a small app and run it on a Kahlali container. The container runs on [RUBIK Pi 3](https://www.rubikpi.ai/) or [Raspberry Pi 5](https://www.raspberrypi.com/products/raspberry-pi-5/), or on a PC or Mac for a trial. The app binds to the Kahlali platform, reads the network status and listens for changes. It takes about 10 minutes, plus the first Gradle download. The app is [`examples/kotlin-network`](../../examples/kotlin-network/).

## Before you start

| You need | Notes |
|---|---|
| A **Kahlali container** running on RUBIK Pi 3 or Raspberry Pi 5 (or on a PC or Mac for a trial), set up | Follow the Quick start of [kahlali-container](https://github.com/kahlali/kahlali-container). Run the container, sign in to the console as `admin`, set the password and finish the setup wizard. |
| **adb** connected to it. adb is the Android command-line tool that installs apps and reads logs | Run `adb connect 127.0.0.1:5555` on the computer that runs adb: the host itself, or a computer with the SSH tunnel described there. `adb devices` lists it as `device`. |
| A **development computer** with JDK 17 or later and the Android SDK (Platform 36, Build-Tools 36.0.0) | Android Studio installs both. No NDK is needed. Gradle, the build tool, must know where the SDK is. Use `export ANDROID_HOME=$HOME/Library/Android/sdk` (macOS) or `export ANDROID_HOME=$HOME/Android/Sdk` (Linux), or write `sdk.dir=…` into `local.properties`. |
| **git**, and network access for the first build | The first build downloads Gradle (about 150 MB). It also downloads the Android Gradle Plugin and its dependencies from Google Maven and Maven Central. |

The commands below run on the development computer. If adb runs on another computer, copy the APK there.

## 1. Build the example

```sh
git clone https://github.com/kahlali/kahlali-sdk.git
cd kahlali-sdk/examples/kotlin-network
./gradlew :app:assembleDebug
```

The result is `app/build/outputs/apk/debug/app-debug.apk`. Your app calls the platform through API stubs: Java classes such as `ICelNetwork`. The build generates them from the frozen AIDL files in `api/aidl_api/`. There is nothing else to install.

## 2. Install it and run it once

```sh
adb install -r app/build/outputs/apk/debug/app-debug.apk
adb logcat -c
adb shell am start -n com.example.cel.network/.MainActivity
adb logcat -d -s CelExample
```

The last command prints the app's lines from the Android log, which is called logcat. You will see:

```text
I CelExample: ICelNetwork: device implements v1, this app was built against v1
I CelExample: NOT AUTHORIZED: add com.example.cel.network to the API allowlist (console: Apps > App permissions > API allowlist), or make it the managed app. (…)
```

That is expected. The app reached the platform, because the version call needs no authorisation. But it is not allowed to read yet. Kahlali allows apps by who they are, so the next step is to allow this one.

## 3. Allow the app

Open the web console (`http://127.0.0.1:8080`) and sign in as `admin`. Go to **Apps › App permissions › API allowlist**, add `com.example.cel.network` and save. It takes effect immediately.

You can also do it from a shell, with the [curl example](../../examples/curl/) and a file that holds the admin password:

```sh
cd ../..     # back to the kahlali-sdk directory
CEL_PASS_FILE=path/to/admin-password-file examples/curl/cel.sh PUT api-clients '{"clients":"com.example.cel.network"}'
```

`PUT api-clients` *replaces* the on-site list. If you already allowed other apps, list them all, separated by commas. A managed app does not need to be listed (for the exception, see [caller identity](01-concepts.md#caller-identity-and-the-api-allowlist)).

## 4. Run it again

```sh
adb logcat -c
adb shell am start -S -n com.example.cel.network/.MainActivity
adb logcat -d -s CelExample
```

Now:

```text
I CelExample: ICelNetwork: device implements v1, this app was built against v1
I CelExample: capabilities: ethernet=true wifi=false cellular=false
I CelExample: default link: ETHERNET
I CelExample:   ETHERNET up=true connected=true validated=true default=true ipv4=172.17.0.5/16
I CelExample: self-heal: healthy (last action NONE)
I CelExample: listening for network events
I CelExample: event: status, default=ETHERNET, 1 link(s)
```

The address depends on your Docker network. The same lines are on the device screen. To see the screen, use [scrcpy](https://github.com/Genymobile/scrcpy), a tool that shows an Android screen on your computer.

## What just happened

1. `bindService(Intent("com.coreedgelab.cel.net.ICelNetwork").setPackage("com.coreedgelab.celshell"))` connected to the platform. The manifest declares `<queries><package android:name="com.coreedgelab.celshell"/></queries>`. This is the standard way to make another package visible on Android 11 and later. On Kahlali the platform package is visible even without it, but keep it; see [AIDL usage](03-aidl.md#manifest-package-visibility).
2. `getInterfaceVersion()` told the app which interface version the device implements.
3. `getCapabilities()`, `getStatus()` and `getRecoveryStatus()` are read calls. They threw `SecurityException` until the app was allowed.
4. `registerCallback()` subscribed to events. The platform immediately sent one `onStatus`.

Next, [AIDL usage](03-aidl.md) explains each of these. [`examples/`](../../examples/) has the other examples: location, Python, C, curl and a web page. To make your own app the managed app and lock the device to it, see the kahlali-container Quick start, step 5.

## If something is different

| You see | Cause | Fix |
|---|---|---|
| `bindService returned false: Kahlali platform not found` | Not a Kahlali device | Check `adb shell pm path com.coreedgelab.celshell`: on Kahlali it prints a path |
| `SDK location not found` during the build | Gradle does not know where the Android SDK is | Set `ANDROID_HOME`, or `sdk.dir` in `local.properties` |
| Still `NOT AUTHORIZED` after step 3 | Typo in the package name, or a pinned certificate that does not match | Look for `CelApiGuard` in `adb logcat -d`: it names the package and the measured SHA-256 |
| `adb: no devices/emulators found` | adb not connected | `adb connect 127.0.0.1:5555` |
| `more than one device/emulator` | adb also sees other devices | `export ANDROID_SERIAL=127.0.0.1:5555`, or `adb -s 127.0.0.1:5555 …` |
| `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | A copy built on another computer is installed. It was signed with another debug key | `adb uninstall com.example.cel.network`, then install again |

More in [Errors and troubleshooting](06-errors.md).
