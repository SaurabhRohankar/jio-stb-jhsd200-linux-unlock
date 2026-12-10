#!/usr/bin/env bash
# debloat_jhs.sh — JHS-series (JHSD200/JHSC200/JHSB200) Stage-1 debloat
#
# Usage: ./debloat_jhs.sh [IP:PORT]     (default 192.168.50.2:5555)
#
# JHS-CRITICAL RULE: com.jio.tr069client is NEVER disabled here.
#   On JHS boxes, tr069client reads persist.iwedia.tr.adb.state=1 at every cold
#   boot and re-opens network ADB on :5555. Disable it and you lose ADB on the
#   next reboot (recovery: factory reset).
set -euo pipefail
A="adb"
[ $# -ge 1 ] && A="adb -s $1"

echo "== 0. Backup =="
OUT_DIR="stb_backup_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$OUT_DIR"
$A shell pm list packages        > "$OUT_DIR/packages.txt"
$A shell settings list global    > "$OUT_DIR/settings_global.txt"
$A shell settings list secure    > "$OUT_DIR/settings_secure.txt"
$A shell getprop                 > "$OUT_DIR/getprop.txt"
echo "   saved to $OUT_DIR/"

echo "== 1. Settings fixes =="
$A shell settings put global adb_allowed_connection_time 0   # no ADB key expiry
$A shell settings put secure user_setup_complete 1           # fixes broken Home key
$A shell settings put global device_provisioned 1            # marks setup done
$A shell settings put secure inactivity_window_timeout 0     # no 28-min sleep popup
$A shell settings delete secure jio_key_block || true        # frees OTT remote buttons

echo "== 2. Freeze OTA updaters (JHS critical four) =="
for p in com.iwedia.httpupdate com.iwedia.updateservice \
         com.iwedia.pvodupdateservice com.iwedia.updatercuotaservice; do
  echo -n "  $p: "; $A shell pm disable-user --user 0 "$p" 2>&1 | tail -1
done

echo "== 3. Freeze ads / telemetry / bloat =="
for p in com.jio.stbadservice com.jio.systemstats com.rjil.podlogservice \
         com.rjil.jiostblogservice com.jio.adc.aka com.jio.adc.embedded \
         com.jio.bioscopecontentservice com.jio.smartmemorymanager \
         com.jio.appoptimizer com.jiostb.inactivitytimer com.jio.screensaver \
         com.jio.stbwidget com.jio.product.exploremyremote \
         com.jio.stb.remotediagnose com.teamviewer.quicksupport.addon.jio \
         com.aksys.jiogamepad com.jio.stb.bot com.jiostb.fti \
         com.rjil.jio.stb.commandreceiver com.jio.store; do
  echo -n "  $p: "; $A shell pm disable-user --user 0 "$p" 2>&1 | tail -1
done

echo
echo "[+] Done. Package NOT touched (keep it that way): com.jio.tr069client"
echo "    Missing packages just print an error and are skipped — that is fine."
echo "    Undo everything with: ./restore_jhs.sh $1"
