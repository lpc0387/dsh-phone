#!/bin/bash
# Phone wrapper for the APK's musl Node.
#
# 1. SenseVoice's sherpa-onnx addon is glibc-only: route only its worker to the
#    glibc Node wrapper under /root/dsh/phone/glibc-node.
# 2. Keep the DSH Web GUI origin stable (127.0.0.1:46699) so the system browser
#    cookie/bookmark survives a DSH restart; the launch script asks for --port 0.
for arg in "$@"; do
  case "$arg" in
    */dsh-experimental-speech-to-text-sensevoice/lib/worker.js|*/dsh-sensevoice-glibc/lib/worker.js)
      exec /root/dsh/phone/glibc-node "$@"
      ;;
  esac
done
args=("$@")
if [ $# -gt 0 ]; then
  case "${args[0]}" in
    /opt/dsh/bin/dsh|*/lib/node_modules/@deepseek-ai/dsh/lib/bin.js)
      for ((i=0; i<${#args[@]}; i++)); do
        if [ "${args[$i]}" = "--port" ] && [ $((i+1)) -lt ${#args[@]} ] && [ "${args[$((i+1))]}" = "0" ]; then
          args[$((i+1))]=46699
        fi
      done
      ;;
  esac
fi
exec /opt/dsh/node/bin/node.orig "${args[@]}"
