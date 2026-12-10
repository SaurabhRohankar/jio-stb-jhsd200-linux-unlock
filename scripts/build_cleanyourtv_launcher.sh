#!/usr/bin/env bash
# build_cleanyourtv_launcher.sh — build the open-source CleanYourTV launcher and
# install it on the STB, then swap it in as home and disable the stock launcher.
#
# Requires: JDK 17-22 (JAVA_HOME), Android SDK with platform 34 + build-tools 34
# (AGP auto-downloads them if SDK licenses are accepted), adb connected.
#
# Usage: ./build_cleanyourtv_launcher.sh [IP:PORT]   (default 192.168.50.2:5555)
set -euo pipefail
TARGET="${1:-192.168.50.2:5555}"
REPO_DIR="${CLEANYOURTV_DIR:-$PWD/cleanyourtv}"

echo "[1/5] Clone CleanYourTV (MIT license) ..."
[ -d "$REPO_DIR" ] || git clone --depth 1 https://github.com/Gathin23/cleanyourtv "$REPO_DIR"

echo "[2/5] Build launcher ..."
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
export JAVA_HOME="${JAVA_HOME:?set JAVA_HOME to a JDK 17-22, e.g. ~/.local/share/mise/installs/java/17.0.20+101}"
( cd "$REPO_DIR/launcher" && ./gradlew assembleDebug --no-daemon -q )

APK="$REPO_DIR/launcher/app/build/outputs/apk/debug/app-debug.apk"
echo "[3/5] Install $APK ..."
adb -s "$TARGET" install -r "$APK"

echo "[4/5] Disable stock Jio launcher and set CleanYourTV as home ..."
adb -s "$TARGET" shell pm disable-user --user 0 com.iwedia.ui.rjio.launcher.reliance
adb -s "$TARGET" shell cmd package set-home-activity com.gathin.tvhome/.MainActivity

echo "[5/5] Verify ..."
adb -s "$TARGET" shell input keyevent KEYCODE_HOME; sleep 2
FOCUS="$(adb -s "$TARGET" shell dumpsys window 2>/dev/null | grep mCurrentFocus)"
echo "    focused window: $FOCUS"
case "$FOCUS" in
  *com.gathin.tvhome*) echo "[+] SUCCESS — CleanYourTV is the home screen." ;;
  *) echo "[!] Home did not land on the launcher — check the TV screen." ;;
esac
