# dsh-phone

**DeepSeek Harness in your pocket.** The whole agent runs inside the app: node, dsh, the hands
that can see and touch the screen, and the seat that joins your other devices. No runtime
download after install, no cable, no server in the middle.

[![release](https://img.shields.io/github/v/release/lpc0387/dsh-phone?style=flat-square)](https://github.com/lpc0387/dsh-phone/releases/latest)
[![licence](https://img.shields.io/github/license/lpc0387/dsh-phone?style=flat-square)](LICENSE)
![platform](https://img.shields.io/badge/platform-android%20arm64-3ddc84?style=flat-square)
![size](https://img.shields.io/badge/APK-243%20MB-5b7cfa?style=flat-square)

[**Download the APK**](https://github.com/lpc0387/dsh-phone/releases/latest) · arm64 · Android 8.0+
· 243 MB · first start in seconds

<img src="docs/screenshots/phone-home.png" alt="The DSH screen on a phone: native top bar with the seat address and hand state, the agent's own UI below" width="330">

中文：把 DSH 整個裝進手機——APK 裡帶著 node、dsh、手機端插件，裝上就能用，啟動不需聯網拉環境；
它還能透過無障礙服務「看見並操作」手機螢幕，並以一個席位加入你的其他裝置。底層是
[nanoMuse](https://github.com/nano-muse/nanoMuse)（GPL-3.0），借用之處在下方逐條註明。

## What you get

- **The agent runs on the phone.** `dsh web` is served from a loopback port inside the app and
  shown in a native shell, so the screen, the sessions and the workspace are the phone's own.
- **Hands.** Through the accessibility service the agent can read the screen tree, screenshot,
  tap, swipe and type — the phone becomes a device it can operate, not just a window into one.
- **A seat in the room.** One QR code from your hub makes this phone a seat of
  [`dsh-peer`](https://github.com/lpc0387/dsh-peer), reachable by `@` from your other devices.
- **Everything in the APK.** Node 24 (musl, arm64), the `@deepseek-ai/dsh` tree, the profile, the
  two plugins and the ICU data. Nothing is fetched after install.

## Install

1. **Download** `dsh-phone-<version>-arm64.apk` from the [latest release](https://github.com/lpc0387/dsh-phone/releases/latest).
2. **Side-load it.** HyperOS and MIUI show an ICP notice for apps not filed in China: choose
   `继续安装`. Android may warn about an unknown developer; that is expected for a side-load.
3. **Open `DSH`** (blue `d` icon). The first start unpacks the runtime out of the APK.
4. **Add a model key** in the welcome dialog, or sign in to a DeepSeek account.
5. **Optional, for the hands:** Settings → Accessibility → `DSH` → on. Android resets this
   permission after every reinstall, so it is worth checking after an update.

Minimum: arm64 phone, Android 8.0 (API 26). Package `io.github.nanomuse.app`; the app ships two
launcher entries, `nanoMuse` (the original app) and `DSH` (this screen).

## First start, measured

Cold app data, real arm64 phone, Android 17, one tap on the icon:

| Step | Time |
|---|---|
| Runtime unpacked out of the APK (680 MB, 51 810 files) | **4.8 s** |
| Hands bridge listening on loopback | **6 s** |
| `dsh web` serving its authenticated URL | **24 s** |
| Screen usable | **26 s** |

The first build took over 25 minutes for the same thing, and issue #1 recorded it. The unpack
now runs as a plain Android process with the platform's own `tar`, and the tree is verified file
by file before the screen serves it. Three details were worth the trouble:

- Android refuses to execute a program kept in the app's own data directory, so the sandbox's
  `busybox` cannot be run directly; `/system/bin/tar` does the whole unpack, links included.
- Alpine's node reads locales from `icudt76l.dat`, not from the binary. Without it every locale
  call throws `RangeError: Invalid language tag` and half the profile fails to import.
- A `package.json` saved by a Windows editor carried a UTF-8 BOM, and dsh skips a profile bundle
  it cannot parse, so a plugin can be silently absent.

## Using it

| What | Where |
|---|---|
| Model key | welcome dialog, or Settings → Models |
| Theme | Settings → Appearance (`system` follows the phone) |
| Hands permission | Android Settings → Accessibility |
| Log of the last boot | `Android/data/io.github.nanomuse.app/files/dsh.log` (`adb pull` or share it) |
| Seat address | the top bar: `手机 · 127.0.0.1:<port> · 手在线` |

Leaving the screen stops the server: the app has no foreground service yet, which is the next
piece of work rather than a hidden bug.

## Joining a room

The room protocol lives in the companion plugin [`dsh-peer`](https://github.com/lpc0387/dsh-peer).
A phone cannot dial SSH, so it joins over one outbound WebSocket through the hub's existing TLS
port, using an invitation the hub issues as a QR code: one code, one device, ten minutes.

```
hub panel ── invitation (code + seat + token + url + name) ──▶ QR / dshpeer://join?…
                                                     │
                                          phone scans or pastes
                                                     ▼
                        ~/.dsh-peer/seat.json ──▶ plugin reconnects as that seat
                                                     ▼
                        gateway promotes the token on first hello ──▶ seat online
```

The same line can be pasted, or delivered as an intent
(`am start -a android.intent.action.VIEW -d 'dshpeer://join?…'`). Deleting a seat from the hub's
panel drops its token and any invitation that named it.

## How it is put together

```
┌─────────────────────────────── the phone ───────────────────────────────┐
│  nanoMuse app (GPL-3.0)                                                 │
│    ├─ Alpine rootfs + PRoot sandbox     ← borrowed, see below           │
│    ├─ MinisAccessibilityService (hands) ← borrowed, see below           │
│    └─ DSH screen (this repository)                                      │
│          ├─ unpacks node + dsh that ship in the APK                     │
│          ├─ serves the dsh web UI in a native shell                     │
│          └─ bridges the hands over a device protocol                    │
└─────────────────────────────────────────────────────────────────────────┘
```

| Piece | File | What it does |
|---|---|---|
| `DshRuntime` | `android/.../dsh/DshRuntime.kt` | unpacks the bundle, starts `dsh web` on a free port, serves the hands bridge |
| `DshActivity` | `android/.../dsh/DshActivity.kt` | the screen: top bar, boot card, banner, WebView card, log |
| `DshJoin` | `android/.../dsh/DshJoin.kt` | turns one join line into `seat.json` and restarts the host |
| `DshHandsClient` | `android/.../dsh/DshHandsClient.kt` | the loopback device protocol between app and dsh |
| `package-runtime.mjs` | repository root | builds `bootstrap.bin`: node, dsh tree, profile, plugins, ICU data |

## Building

Needs Node 24, JDK 21, Android SDK with NDK r27c, and about 3 GB of disk.

```sh
# 1. the runtime that goes inside the APK (node + dsh + profile + plugins + ICU data)
node package-runtime.mjs                  # writes nanoMuse/android/src/android/app/src/main/assets/bootstrap.bin

# 2. the APK
cd nanoMuse/android/src/android
./gradlew :app:assembleRelease            # signed with the key named in keystore.properties
```

`bootstrap.bin` is a build artifact and is not committed. The signing key is not in this
repository either; `keystore.properties` is git-ignored.

## Phone-side runtime helpers

The phone workspace also held two runtime helpers that are not part of the stock
APK bundle: [`phone/glibc-node`](phone/glibc-node) runs the glibc Node/Ubuntu
userland for the SenseVoice worker, and [`phone/node-wrapper.sh`](phone/node-wrapper.sh)
routes that worker to it and pins the DSH Web port to `46699`. See
[`phone/README.md`](phone/README.md) for what the phone had installed and the
upgrade caveat.

The same phone workspace contained a separate plugin project, `dsh-cos-drive`
(Tencent Cloud COS drive UI and assistant tools). It is preserved at
<https://github.com/lpc0387/dsh-cos-drive>.

## Releases and upkeep

A release is one APK plus notes: the version baked into the runtime (`BUNDLE_VERSION`), the app's
`versionName` and `versionCode`, the README's numbers and the release notes move together.

When a new `@deepseek-ai/dsh` is published, the runtime is rebuilt against it, the app version is
bumped, the build is exercised on a real phone, and a new release replaces the old asset. The
same pass answers issues and keeps this README true. Nothing updates itself on the phone: a new
build is a new APK, because a dsh that swapped its own dependencies under a tested tree is a
support problem, not a feature.

## Troubleshooting

| Symptom | Cause and fix |
|---|---|
| `未查询到此应用的 ICP 备案信息` while installing | HyperOS/MIUI notice for unfiled apps: choose `继续安装` |
| The hands show `手离线` | The accessibility service is off; Android resets it on reinstall |
| Screen says `安装失败` with `Permission denied` | The unpack tried to execute a sandbox binary; this build uses `/system/bin/tar` — update to 1.0.11 or newer |
| Page loads but plugins report missing services | The runtime shipped without ICU data; update to 1.0.11 or newer |
| Settings → Agent presets shows 加载失败 on 标准模式 / 创造模式 | Fixed in 1.0.12: the phone profile now leaves `plugin-manager` on and the cordis preset has its required config. Update to 1.0.12 or newer |
| 网页无法打开 `net::ERR_CONNECTION_REFUSED` while the top bar still says 在线 | Fixed in 1.0.13: a second screen could start a second dsh web while the old one was still running, and the second one crashed. One server at a time now, and the screen restarts it when it stops. Update to 1.0.13 or newer |
| A task stops the moment it runs a command (`Segmentation fault` in the app log) | Fixed in 1.0.15: koffi's loader tried its glibc addon first and crashed Node on Alpine; the musl addon is used first now |
| `cannot start "bash"` or a ripgrep provider failure when a task runs | Fixed in 1.0.15: the bundle carries Alpine's bash and the unpack makes bash and the bundled `rg` executable. The rg path was fixed in 1.0.16 (the nested `dsh/node_modules` copy) |
| The phone's own agent says it has no way to see or tap the phone screen | Fixed in 1.0.16: the `dsh-phone-hands` bundle patch inserts its row, the plugin injects `tools`, and the app's hand connects to the plugin's endpoint (port 8788) instead of a standalone server. `phone_status` / `phone_screen` / `phone_act` / `phone_task` appear in the agent's tool list |
| After an APK update the phone's installed plugins (e.g. dsh-mnemon) disappear | Fixed in 1.0.16: a runtime re-unpack keeps the existing `profiles/web` metadata (`package.json`, `cordis.patch.yml`, lock files) |
| After updating, `phone_screen` returns未知界面 or `phone_act` says `no accessibility service` | Android/MIUI resets the accessibility service on app update: open Settings → Accessibility → nanoMuse, or run `adb shell settings put secure enabled_accessibility_services io.github.nanomuse.app/com.openminis.app.accessibility.MinisAccessibilityService` **after** the app has started |
| Phone peer panel opens clipped: no title, no close `×`, only the middle of the message list | Fixed in 1.0.17: on a narrow (< 640px) viewport the dsh-peer panel is a fixed bottom sheet with a backdrop instead of a 380px popover pinned above the (possibly mid-screen) dragged orb |
| In-app file picker never opens for `+ → 文件` / `/file`; voice says 麦克风权限未开启 or `Could not start audio source` | Fixed in 1.0.18: `onShowFileChooser` opens `ACTION_OPEN_DOCUMENT`; `onPermissionRequest` grants audio capture; the manifest declares `MODIFY_AUDIO_SETTINGS` (Chromium WebRTC audio requires it alongside `RECORD_AUDIO`) |
| After a restart the speech worker exits: `Cannot find package '@deepseek-ai/schemastery'` | Fixed in 1.0.18: the profile's `node_modules/@deepseek-ai` symlink now targets the PRoot path `/opt/dsh/lib/node_modules/@deepseek-ai/dsh/node_modules/@deepseek-ai` instead of a host-absolute path |
| On a phone joined through the gateway the peer panel lists only itself (`仅本机`, `1/1 在线`) | Fixed in 1.0.18 (dsh-peer 0.6.5): the gateway client stores the seat directory from `hello-ack`/`rows`/`seats`; the snapshot includes room seats in its devices and counts them in `overall` |
| Chat asks for a key and nothing else works | Add a model key first: the welcome dialog, or Settings → Models |

## What is borrowed, and from where

This part is deliberately first, and explicit:

| Borrowed | Where it comes from | Licence |
|---|---|---|
| The whole Android app (OpenMinis 1.13 subtree) | [nanoMuse](https://github.com/nano-muse/nanoMuse) | GPL-3.0 |
| `MinisAccessibilityService`: reading the screen tree, dispatching gestures | same repository (`com.openminis.app.accessibility`) | GPL-3.0 |
| The Alpine + PRoot sandbox (`PRootKernel`, `ShellExecutor`, the rootfs assets) | same repository (`com.openminis.app.sandbox`) | GPL-3.0 |
| The shape of the device protocol (`device` / `device_request` / `device_result`, the `screen` result fields) | same repository's hands | GPL-3.0 |
| The Alpine runtime idea (node inside a phone sandbox) | same repository's hands runtime | GPL-3.0 |

Because the app is GPL-3.0, **this fork is GPL-3.0 as well**, and the source lives in the fork:
[`feature/dsh-inside`](https://github.com/lpc0387/nanoMuse/tree/feature/dsh-inside). Nothing here
is redistributed as a binary without that source. The Kotlin files carry a line saying what each
one stands on.

## Licence

GPL-3.0, inherited from nanoMuse. See [LICENSE](LICENSE).
