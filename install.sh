#!/usr/bin/env bash
# Build Static FM, install it on the TV over ADB, let it read the TV's sound and open it.
#   TV_HOST=<tv ip> ./install.sh
#   TV_HOST=<tv ip> SCREENSAVER=1 ./install.sh   # also make it the screensaver
#   TV_HOST=<tv ip> ./install.sh --uninstall
# Needs adb on PATH. Without TV_HOST it uses the one device adb already sees (USB, say).
set -euo pipefail
cd "$(dirname "$0")"
PKG=io.github.cleanyourtv.staticfm
if [ -n "${TV_HOST:-}" ]; then
  export ANDROID_SERIAL="$TV_HOST:5555"
  adb connect "$ANDROID_SERIAL" >/dev/null
fi
tv() { adb shell "$@"; }

if [ "${1:-}" = --uninstall ]; then
  tv "case \$(settings get secure screensaver_components) in $PKG/*) settings delete secure screensaver_components;; esac; pm uninstall $PKG"
  exit 0
fi

[ -f local.properties ] || { [ -n "${ANDROID_HOME:-}" ] && echo "sdk.dir=${ANDROID_HOME//\\//}" > local.properties; } || true
if [ -n "${JAVA_HOME:-}" ]; then export PATH="$JAVA_HOME/bin:$PATH"; fi
./gradlew assembleRelease -q --console=plain
adb install -r app/build/outputs/apk/release/app-release.apk

# The Visualizer on the output mix needs RECORD_AUDIO; granting it here saves the prompt on the TV.
tv "pm grant $PKG android.permission.RECORD_AUDIO" || echo "Could not grant RECORD_AUDIO; the app asks on first open."
# Notification access, so the picture can name the track that is playing.
tv "cmd notification allow_listener $PKG/$PKG.TrackListener" || echo "Could not give notification access; no track card will show."
if [ "${SCREENSAVER:-}" = 1 ]; then
  tv "settings put secure screensaver_components $PKG/.GrainDream; settings put secure screensaver_enabled 1"
fi
tv "am start -n $PKG/.GrainActivity >/dev/null; echo opened"
echo "Installed. Left/Right: style, Up/Down: colours, OK: how much it follows the music, Back: leave."
