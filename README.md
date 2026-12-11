# dsh-phone — DeepSeek Harness on the phone

A phone build that runs **DeepSeek Harness inside the app** and lets it *see and touch* the
screen. It is a fork of [nanoMuse](https://github.com/nano-muse/nanoMuse) with one added screen:
the app already ships an Alpine sandbox and an accessibility "hands" bridge, so a second
launcher entry can run `dsh web` there and hand it the device.

```
┌─────────────────────────────── the phone ───────────────────────────────┐
│  nanoMuse app (GPL-3.0)                                                 │
│    ├─ Alpine rootfs + PRoot sandbox     ← from this project             │
│    ├─ MinisAccessibilityService (hands) ← from this project             │
│    └─ DSH screen (this repository)                                      │
│          ├─ unpacks node + dsh that ship in the APK                     │
│          ├─ serves the dsh web UI in a native shell                     │
│          └─ bridges the hands over a device protocol                    │
└─────────────────────────────────────────────────────────────────────────┘
```

## What is borrowed, and from where

This is the part that matters, so it is first and explicit.

| Borrowed | Where it comes from | Licence |
|---|---|---|
| The whole Android app (OpenMinis 1.13 subtree) | [nanoMuse](https://github.com/nano-muse/nanoMuse) | GPL-3.0 |
| `MinisAccessibilityService`: reading the screen tree and dispatching gestures | same repository (`com.openminis.app.accessibility`) | GPL-3.0 |
| The Alpine + PRoot sandbox (`PRootKernel`, `ShellExecutor`, the rootfs assets) | same repository (`com.openminis.app.sandbox`) | GPL-3.0 |
| The shape of the device protocol (`device` / `device_request` / `device_result`, and the `screen` result fields) | same repository's hands | GPL-3.0 |
| The Alpine runtime idea (node inside a phone sandbox) | same repository's hands runtime | GPL-3.0 |

Because the app is GPL-3.0, **this fork is GPL-3.0 as well**, and the source lives in the fork:
[`feature/dsh-inside`](https://github.com/lpc0387/nanoMuse/tree/feature/dsh-inside) —
930 lines across four Kotlin files, the manifest, and an icon. Nothing here is redistributed as a
binary without that source.

## What is new here

- **`DshRuntime`** — unpacks node 24 (musl, arm64) and the `@deepseek-ai/dsh` tree that ship
  *inside the APK*, so the app is usable at once and never fetches a runtime after install;
  starts `dsh web` on a free port and serves the hands protocol beside it.
- **`DshActivity`** — the screen: a native top bar (state chip, seat address, hand state, reload,
  add-a-seat), a rounded sheet that hosts the web UI, scrollbars and rubber-band off, keyboard
  resize on.
- **`DshJoin`** — one `dshpeer://join?…` line (from a QR code or a paste) becomes a seat; it is
  written to the dsh plugin's enrollment file, so joining never means editing YAML.
- **A second launcher entry** with its own name and icon (`DSH`), next to the original app.

## Joining a room

The seat protocol lives in the companion plugin
[`dsh-peer`](https://github.com/lpc0387/dsh-peer): a phone cannot dial SSH, so it joins over one
outbound WebSocket through the hub's existing TLS port, using an invite the hub issues as a QR
code (one code, one device, ten minutes).

## Building

```sh
# 1. the runtime that goes inside the APK (node + dsh + the profile), on a machine with Node 24
node scripts/package-runtime.mjs          # writes app/src/main/assets/bootstrap.bin (~190 MB)

# 2. the APK
cd android/src/android && ./gradlew :app:assembleRelease
```

`bootstrap.bin` is a build artifact and is not committed.

## Status, honestly

- The DSH screen, the hands bridge, the seat invite flow and the app identity are in place and
  were exercised on a real device (screenshots and the exact failures are in the issue).
- **First start is still slow** on a cold install: unpacking ~680 MB through PRoot takes minutes,
  not the seconds it should. The plan is a foreground service with progress, a smaller runtime
  built from the profile's closure, and an uncompressed archive.
- No APK is published here yet, for that reason.

## Licence

GPL-3.0, inherited from nanoMuse. The borrowings above stay attributed in the source as well:
each Kotlin file says what it stands on.
