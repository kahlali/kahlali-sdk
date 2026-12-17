<p align="center"><img src="docs/assets/kahlali-logo.svg" width="120" alt="Kahlali"></p>

# Kahlali SDK

[繁體中文](README.zh-TW.md)

This SDK is for app developers. When your app runs on a Kahlali device and needs to talk to the Kahlali platform, this repository has the interface definitions, a developer guide and examples.

There are two ways to connect, and you can use both:

- **AIDL services**, for Android apps. AIDL is the standard interface Android apps use to call each other. It offers `ICelNetwork` for the network, `ICelLocation` for location and, since 1.1, `ICelDevice` for device management.
- **A local REST API**, for any program that can send HTTP requests and read JSON.

## What you need

Install only what your way of connecting uses. Each item comes with its install command; run it even if you think the tool is already there.

| Software (on your computer) | For | How to install | Version |
|---|---|---|---|
| JDK and the Android SDK | AIDL, the Kotlin examples | Android Studio, or `sudo apt install openjdk-17-jdk` (Ubuntu) / `brew install openjdk@17` (macOS) plus `sdkmanager "platforms;android-36" "build-tools;36.0.0"` | JDK 17 or later, Platform 36. No NDK |
| Python | The Python client and examples | Ubuntu: `sudo apt install python3`. macOS: `xcode-select --install` | 3.8 or later, standard library only |
| A C compiler and make | The C client, `shell-api/tests/run.sh` | Ubuntu: `sudo apt install build-essential`. macOS: `xcode-select --install` | C11 |
| bash and python3 | `shell-api/tests/run.sh` | As above | — |

REST clients reach the device at `127.0.0.1:8080`: run them on the host, or on a computer with the SSH tunnel to it.

## Quick start

For AIDL, take `cel-api-stubs.jar` from a [release](https://github.com/kahlali/kahlali-sdk/releases), put it in your module's `libs/` and add it with `implementation`. Then bind to the service. In Kotlin:

```kotlin
val i = Intent("com.coreedgelab.cel.net.ICelNetwork").setPackage("com.coreedgelab.celshell")
context.bindService(i, conn, Context.BIND_AUTO_CREATE)
// onServiceConnected: val net = ICelNetwork.Stub.asInterface(binder); net.status.defaultLink …
```

Here `conn` is your `ServiceConnection`. The full version is in [AIDL usage](docs/en/03-aidl.md#bind).

For REST, the minimal clients in [`shell-api/`](shell-api/) sign in with a password file and call the API on the device. `CEL_PASS_FILE` is the path to a file that holds your account's password:

```sh
CEL_PASS_FILE=/run/secrets/cel_pw python3 shell-api/python/cel_client.py
make -C shell-api/c && CEL_PASS_FILE=/run/secrets/cel_pw ./shell-api/c/cel_client
shell-api/tests/run.sh        # offline test vectors; with CEL_URL + CEL_PASS_FILE also checks a live device
```

The address is `http://127.0.0.1:8080`, both for an app inside the container and on the host ([RUBIK Pi 3](https://www.rubikpi.ai/) or [Raspberry Pi 5](https://www.raspberrypi.com/products/raspberry-pi-5/), or the PC or Mac of a trial). From another computer, open an SSH tunnel to the host first; see [Where to connect](docs/en/04-rest.md#where-to-connect).

The [developer guide](docs/README.md) has a 10-minute [quick start](docs/en/02-quickstart.md) on the Kahlali container on RUBIK Pi 3 or Raspberry Pi 5.

## Main limits

- **Who may call.** Through AIDL, Kahlali checks which app is calling. The app you hand over to Kahlali is always allowed. Other apps must be on the API allowlist in the console. Through REST, you sign in with a user name and password, and the account's role decides what it may do.
- **Community container edition.** The host manages the network, so Wi-Fi scans, connections and other writes return "unsupported". Reads work.
- **Plain HTTP on the device only.** The examples only show local plain HTTP to `http://127.0.0.1:8080/api/v1`.
- **The default `admin` account** is only for getting started. For real use, create a `user`-role account for your app.
- **Interfaces only grow.** A frozen interface version never changes; check `getInterfaceVersion()` on older devices.

## Learn more

- [Details](docs/details.md): everything this page leaves out, in one place.
- [Calling the platform through AIDL](docs/details.md#calling-the-platform-through-aidl): generating the stubs yourself and the manifest entry.
- [REST API](docs/details.md#rest-api): sign-in, tokens and credentials.
- [Developer guide](docs/README.md) and the [AIDL](docs/en/reference/aidl.md) and [REST](docs/en/reference/rest.md) reference.
- [Examples](examples/): one small runnable example per API.
- [Kahlali SDK Samples](https://github.com/kahlali/kahlali-sample): a complete app, with a simulator for phones and the emulator.

## License

You can choose either license: Apache License 2.0 ([`LICENSE-APACHE`](LICENSE-APACHE)) or MIT ([`LICENSE-MIT`](LICENSE-MIT)). You may use the code in closed-source apps. These licenses do not cover the Kahlali name and logo.
Android is a trademark of Google LLC. Raspberry Pi is a trademark of Raspberry Pi Ltd. RUBIK Pi is a trademark of Thundercomm. Other names are used only to identify the hardware and software they refer to; no affiliation or endorsement is implied. See [TRADEMARK.md](https://github.com/kahlali/kahlali-container/blob/main/TRADEMARK.md).
