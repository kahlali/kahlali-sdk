# 8. Coming soon

[Guide](../README.md) · [繁體中文](../zh-TW/08-coming-soon.md)

> **Not available yet.** Nothing on this page exists yet. It is still planned, and may change before release. Nothing here exists in the current SDK or image, so do not build against it. When a feature ships, we publish its chapter, examples, error codes and generated reference together with it.

## ICelHealth: your app's health, from the platform's point of view

ICelHealth is a new AIDL interface, with the same data over REST. With it, the managed app can see what the platform sees about it:

- **Its own resources**: memory, CPU, threads, open files.
- **Stability**: how long it has been running, how often it was brought back today, ANRs (times it stopped responding), the reason for its last restart.
- **Reclaim risk**: how close it is to being killed for memory.
- **Device state**: temperature, storage, network.
- **Events** (callbacks): memory pressure, thermal throttling, an upcoming scheduled restart.
- **Health heartbeat** (optional): your app reports "I am working, not just alive". If the heartbeat stops, the platform handles it the same way as a hang.

An app sees only its own data. Seeing the whole device needs authorisation. It will follow the same rules as the existing interfaces: caller identity, add-only versions, `getInterfaceVersion()`.

## Managed-app registration through the API

Today an administrator chooses the managed app in the console. A way to do the same through the API does not exist yet. The planned design has safeguards:

| Path | Who | Effect |
|---|---|---|
| Site default | The deployment settings name the package and its signing certificate | Registered at build or first boot |
| Administrator | Console or REST with an `admin` account | Registered immediately, recorded in the activity log |
| The app itself (AIDL) | Your app asks | **Only a request.** It is approved automatically if the package and certificate are on the site's allowlist. Otherwise an administrator approves it |

Some rules will not be relaxed:

- An app can never make itself the managed app on its own.
- Only an administrator can lock the device.
- Identity comes from the platform, never from parameters.
- A crash never unregisters an app.
- Every change is recorded.

On the community edition, requests are approved automatically while developer mode is on. Otherwise, one tap on the device screen confirms them.

## Brand packs (preview)

We plan to apply a **brand pack** when the container starts; it does not exist yet. It covers the product name, colour palette, logo, icon colours, wallpaper, the names of the built-in apps and the look of the web console. So a device can carry your brand instead of the Kahlali brand, without rebuilding the image. The container's boot animation and system fonts are not part of the planned brand packs.

Your brand pack will need its own id. Ids kept for the official Kahlali brand, such as any id that starts with `kahlali`, cannot be used. The brand pack tool will refuse to build such a pack. If one is mounted anyway, the container will ignore it and say why in `docker logs`. The official brand is already in the image, so there is nothing to mount for it.

The licence points below already apply today. See [LICENSE-IMAGE](https://github.com/kahlali/kahlali-container/blob/main/LICENSE-IMAGE), sections 3 and 6:

- **You may replace** the Kahlali brand completely with your own: name, logo, boot animation, wallpaper. Or you may turn the animations off.
- **You may not modify** the Kahlali brand assets. That means no edited, recoloured or derived versions of the Kahlali logo, character, boot animation or wallpaper.
- **Releasing a product under your own brand** is a commercial deployment. That covers devices or services provided to others for a fee, and production use. It needs a separate agreement with the copyright holder. See the [Kahlali container README](https://github.com/kahlali/kahlali-container/blob/main/README.md) for contact. Evaluation, development and demonstrations do not need one.

---

Android is a trademark of Google LLC. Kahlali is based on the Android Open Source Project (AOSP).
