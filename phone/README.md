# Phone-side runtime helpers

These two scripts were recovered from the dsh-phone 1.0.18 app's own workspace
(`/root/dsh/phone`). They are the phone-side workarounds used to run the local
SenseVoice speech worker on the Alpine/musl runtime. They are **not** part of the
stock APK bundle; keep them with the phone's runtime files when rebuilding or
upgrading the app.

| File | Purpose |
|---|---|
| `glibc-node` | Runs a glibc Node binary (`/opt/node-glibc/bin/node`) through the Ubuntu base loader (`/opt/ubuntu-base/.../ld-linux-aarch64.so.1`) with the bundled `sherpa-onnx` libraries on the library path. Needed because `sherpa-onnx-node` / `onnxruntime` are glibc-only and cannot load in Alpine's musl Node. |
| `node-wrapper.sh` | Wrapper for the APK's `/opt/dsh/node/bin/node`. It routes SenseVoice worker processes (`.../lib/worker.js`) to `glibc-node`, and rewrites the DSH Web launch argument `--port 0` to `46699` so the origin stays stable for a system-browser cookie/bookmark. Everything else runs the original musl Node (`node.orig`). |

## What the phone had installed

- `/opt/ubuntu-base` — Ubuntu 24.04.5 arm64 base userland (glibc 2.39 libraries).
- `/opt/node-glibc` — official Node.js 24.24.0 linux-arm64 build.
- `/root/dsh/phone/glibc-node` and `/root/dsh/phone/node-wrapper.sh` — the files here.
- `/root/.dsh/profiles/web/node_modules/dsh-sensevoice-glibc` — a copy of the
  SenseVoice plugin whose worker spawn uses `/root/dsh/phone/glibc-node`.
- `/root/.dsh/profiles/web/cordis.patch.yml` — disables the stock
  `speech-to-text-sensevoice` entry and inserts `speech-to-text-sensevoice-glibc`.
- `/root/.dsh/speech-to-text/sensevoice/models` — SenseVoice model files.
- `/opt/dsh/node/bin/node.orig` — backup of the APK's musl Node binary.

## Upgrade caveat

An APK upgrade replaces `/opt/dsh/node/bin/node` and the DSH tree. The stock
1.0.18 APK already fixes the WebView file picker, microphone capture, and the
profile `@deepseek-ai` symlink, but it does not bundle the glibc Node/Ubuntu base
or recreate the Node wrapper. On a phone that relies on local SenseVoice, either
package these files into the runtime or reinstall the wrapper after an upgrade.
The plugin copy under `profiles/web/node_modules` survives an upgrade because the
app preserves the profile metadata and extra profile modules.

## Related project found in the same phone workspace

`/root/dsh/dsh-cos-drive` — a separate DSH plugin for Tencent Cloud COS (embedded
drive UI, assistant tools, multipart uploads, presigned links). It is preserved at
<https://github.com/lpc0387/dsh-cos-drive>.
