# dsh-phone — DeepSeek Harness on the phone

**[Download the APK](https://github.com/lpc0387/dsh-phone/releases/latest)** · arm64, Android 8.0+,
242 MB, everything inside.

A phone build that runs **DeepSeek Harness inside the app** and lets it *see and touch* the
screen. It is a fork of [nanoMuse](https://github.com/nano-muse/nanoMuse) with one added screen:
the app already ships an Alpine sandbox and an accessibility "hands" bridge, so a second
launcher entry can run `dsh web` there and hand it the device.

中文：这是一个把 **DSH 直接装进手机** 的版本——APK 里带着 node、dsh 和手机端插件，装上就能用，
启动时不需要联网拉环境；它还能通过无障碍服务「看见并操作」手机屏幕。底层是 nanoMuse
（GPL-3.0），借用之处在下面的表格里逐条写明。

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
four Kotlin files, the manifest, and an icon. Nothing here is redistributed as a binary without
that source.

## What is new here

- **`DshRuntime`** — unpacks node 24 (musl, arm64) and the `@deepseek-ai/dsh` tree that ship
  *inside the APK*, so the app is usable at once and never fetches a runtime after install;
  starts `dsh web` on a free port and serves the hands protocol beside it.
- **`DshActivity`** — the screen: a native top bar (state chip, seat address, hand state, reload,
  add-a-seat), a rounded sheet that hosts the web UI, scrollbars and rubber-band off, keyboard
  resize on, and a log of what the boot said (app-specific external storage, `dsh.log`).
- **`DshJoin`** — one `dshpeer://join?…` line (from a QR code or a paste) becomes a seat; it is
  written to the dsh plugin's enrollment file, so joining never means editing YAML.
- **A second launcher entry** with its own name and icon (`DSH`), next to the original app.

## Install

1. Download `dsh-phone-1.0.11-arm64.apk` from the [latest release](https://github.com/lpc0387/dsh-phone/releases/latest).
2. Side-load it. HyperOS/MIUI shows an ICP notice for apps not filed in China: choose 继续安装.
3. Open the **DSH** entry (blue `d` icon). The first start unpacks the runtime from the APK.
4. Add a model API key from the welcome dialog, or sign in to a DeepSeek account.
5. Optional, for the hands: enable the app's accessibility service (Settings → Accessibility → DSH).
   Android resets that permission after every reinstall.

## First start, measured

Cold app data, real arm64 phone, Android 17, first tap on the icon:

| Step | Time |
|---|---|
| Runtime unpacked out of the APK (680 MB, 51 810 files) | **4.8 s** |
| Hands bridge listening on loopback | **6 s** |
| `dsh web` serving its authenticated URL | **24 s** |
| Screen usable | **26 s** |

That number is the whole point of this build. The first attempt took over 25 minutes: it
extracted the archive *inside* PRoot, where every write is a syscall the sandbox has to
interpret. The unpack now runs as a plain Android process, using the platform's own `tar`, and
the tree it writes is checked file by file before the screen serves it.

Three things had to be fixed along the way and are worth writing down, because each looked like
"the app is broken":

- Android does not let an app execute a program from its own data directory, so the sandbox's
  `busybox` cannot be started directly; the platform `tar` (`/system/bin/tar`) does the job.
- Alpine's node takes its locales from an ICU data file, not from the binary. Without
  `icudt76l.dat` half the profile fails to import with `RangeError: Invalid language tag`.
- A `package.json` saved by a Windows editor had a UTF-8 BOM, and dsh skips a profile bundle it
  cannot parse: the plugin was simply not there.

## Joining a room

The seat protocol lives in the companion plugin [`dsh-peer`](https://github.com/lpc0387/dsh-peer):
a phone cannot dial SSH, so it joins over one outbound WebSocket through the hub's existing TLS
port, using an invite the hub issues as a QR code (one code, one device, ten minutes). The app
also takes the same line pasted by hand or sent as an `am start` intent.

## Building

```sh
# 1. the runtime that goes inside the APK (node + dsh + the profile), on a machine with Node 24
node scripts/package-runtime.mjs          # writes app/src/main/assets/bootstrap.bin (~205 MB)

# 2. the APK
cd android/src/android && ./gradlew :app:assembleRelease
```

`bootstrap.bin` is a build artifact and is not committed.

## Status, honestly

- What works on a real device: the DSH screen, the hands bridge (screenshot and gesture), the
  seat invite flow, the app identity, and a cold start in seconds.
- What is not there yet: no foreground service, so leaving the screen stops the server; the
  hands need the accessibility permission re-granted after a reinstall; and there is no store
  listing.
- The APK is the only upgrade path on purpose: a dsh that updated itself could change its own
  dependencies under a tree that was tested as one piece.

## Licence

GPL-3.0, inherited from nanoMuse. The borrowings above stay attributed in the source as well:
each Kotlin file says what it stands on.
