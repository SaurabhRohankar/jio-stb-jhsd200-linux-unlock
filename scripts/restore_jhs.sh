#!/usr/bin/env bash
# restore_jhsd200.sh — undo the Stage-1 debloat on the JHSD200 v3
# Usage: ./restore_jhsd200.sh [STB_IP]   (default 192.168.50.2:5555)
# Requires ADB connectivity to the box (same network, or the lab cable).
set -euo pipefail
TARGET="${1:-192.168.50.2:5555}"

PKGS=(
  com.iwedia.httpupdate com.iwedia.updateservice
  com.iwedia.pvodupdateservice com.iwedia.updatercuotaservice
  com.jio.stbadservice com.jio.systemstats com.rjil.podlogservice
  com.rjil.jiostblogservice com.jio.adc.aka com.jio.adc.embedded
  com.jio.bioscopecontentservice com.jio.smartmemorymanager
  com.jio.appoptimizer com.jiostb.inactivitytimer com.jio.screensaver
  com.jio.stbwidget com.jio.product.exploremyremote
  com.jio.stb.remotediagnose com.teamviewer.quicksupport.addon.jio
  com.aksys.jiogamepad com.jio.stb.bot com.jiostb.fti
  com.rjil.jio.stb.commandreceiver com.jio.store
  com.iwedia.ui.rjio.launcher.reliance   # if you disabled the stock launcher
)

echo "[*] Re-enabling frozen packages on $TARGET ..."
for p in "${PKGS[@]}"; do
  echo -n "  $p: "
  adb -s "$TARGET" shell pm enable --user 0 "$p" 2>&1 | tail -1
done

echo "[*] Restoring settings ..."
adb -s "$TARGET" shell settings delete global adb_allowed_connection_time
adb -s "$TARGET" shell settings delete secure inactivity_window_timeout
adb -s "$TARGET" shell settings delete secure user_setup_complete
adb -s "$TARGET" shell settings delete global device_provisioned

echo "[+] Done. Cold power-cycle (pull 12V, 5 s) to reapply stock home."
