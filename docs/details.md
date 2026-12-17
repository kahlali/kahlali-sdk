# Kahlali SDK: details

[繁體中文](details.zh-TW.md)

This page has the details that the [README](../README.md) leaves out. Read the README first.

## Two ways to connect

There are two ways to connect, and you can use both:

- **AIDL services**, for Android apps. AIDL is the standard interface Android apps use to call each other. They work from Java and Kotlin, and from .NET through a binding.
- **A local REST API**, for any program that can send HTTP requests and read JSON.

On the AIDL side there are two interfaces:

- `ICelNetwork`: network status, connection self-heal state and Wi-Fi scan. Connection self-heal means the connection comes back by itself after it drops. In the community container edition the host manages the network, so scans, connections and other writes return "unsupported". Reads work.
- `ICelLocation`: location capability.
- `ICelDevice` (since 1.1): restart, device identifiers, clock and time zone, your own managed / locked state. Managed apps only.

[`api/`](../api/) holds the frozen AIDL definitions and a Gradle script that turns them into Java stubs. Stubs are the code your app uses to call these services.

On the REST side there are:

- [`openapi/openapi.json`](../openapi/openapi.json): the part of `/api/v1` meant for apps, described in OpenAPI format.
- [`shell-api/`](../shell-api/): minimal clients in Python and C.

Interfaces only grow; nothing is removed. A frozen interface version never changes, and new methods come in a new version. The stubs tell you which version the device implements (`getInterfaceVersion()`). That way your app can use fewer features on an older device and still run properly.

## Developer guide and examples

- **[Developer guide](README.md)**: concepts, a 10-minute [quick start](en/02-quickstart.md) on the Kahlali container on RUBIK Pi, how to use AIDL and REST, building your own UI on the REST API, error codes and an FAQ. It also has the [AIDL](en/reference/aidl.md) and [REST](en/reference/rest.md) reference, generated from the files in this repository by `tools/gen-reference.py`.
- **[Examples](../examples/)**: one small example per API that you can run. There are examples in Kotlin (network, location), Python, C and curl, and a dashboard in plain HTML and JavaScript.

## Calling the platform through AIDL

Each [release](https://github.com/kahlali/kahlali-sdk/releases) comes with a stub jar (`cel-api-stubs.jar`). Put it in your module's `libs/` and add it with `implementation`. Do not use `compileOnly`, because the stubs have to be packaged in your APK.

You can also generate the same stubs yourself from the frozen AIDL in this repository. Copy `gradle/cel-api.gradle` and `api/aidl_api/` into your project, and keep them in the same place relative to each other. Then add this to an Android module:

```groovy
apply from: '../gradle/cel-api.gradle'   // generates ICelNetwork / ICelLocation / ICelDevice from api/aidl_api/<module>/<version>/
```

All it needs is `aidl` from the Android SDK build-tools. `./gradlew :<module>:celApiStubsJar` produces a standalone `cel-api-stubs.jar`.

The Kotlin code that binds to the service is in the [README](../README.md#quick-start).

Add `<queries><package android:name="com.coreedgelab.celshell"/></queries>` to your manifest. This is the standard Android way to declare that you use another package. On Kahlali the platform package is visible even without it.

The platform decides whether to allow a call by the **caller's identity**: the UID, then the package name, then the signing certificate. The app you hand over to Kahlali is always allowed. Other apps have to be added to the allowlist in the console. Your app holds no password or token.

For a complete example, see the [Kahlali SDK Samples](https://github.com/kahlali/kahlali-sample). It also has a simulator for phones and the emulator.

## REST API

- The default address is `http://127.0.0.1:8080/api/v1`, which is on the device itself. The examples only show local plain HTTP.
- Sign in first with `POST auth/login` to get a Bearer token. The token is valid for 12 hours (see `expires_in`). Before it expires, get a new one with `POST auth/refresh`.
- There are two ways to give credentials. One is `CEL_USER` (default `admin`) plus `CEL_PASS_FILE`, the path to a file that holds the password. Do not put the password on the command line or in an environment variable. The other is to give `CEL_TOKEN` directly.
- The default `admin` is only there to get you started quickly; right after setup it is the only account. For real use, create an account with the `user` role for your app and set `CEL_USER` to it.

The commands that run these clients are in the [README](../README.md#quick-start).

The Python client uses only the standard library (Python 3.8+). The C client uses only POSIX sockets.

More complete examples that you can run are in [`examples/python-rest`](../examples/python-rest/) and [`examples/curl`](../examples/curl/). `python-rest` shows signing in, renewing the token, capabilities, the managed app, Wi-Fi and error handling, with the standard library only. The common calls and what to watch for are listed in [Common tasks](en/04-rest.md#common-tasks). If `CEL_PASS_FILE` is not set, these examples ask for the password in the terminal, and what you type is not shown.

## License

You can choose either license: Apache License 2.0 ([`LICENSE-APACHE`](../LICENSE-APACHE)) or MIT ([`LICENSE-MIT`](../LICENSE-MIT)). You may use the code in closed-source apps. These licenses do not cover the Kahlali name and logo.

Android is a trademark of Google LLC. Kahlali is based on the Android Open Source Project (AOSP). Other names belong to their owners and are used only to identify what Kahlali works with. See [TRADEMARK.md](https://github.com/kahlali/kahlali-container/blob/main/TRADEMARK.md).
