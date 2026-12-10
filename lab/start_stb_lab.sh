#!/usr/bin/env bash
# start_stb_lab.sh — relaunch the offline TR-069 unlock lab (Linux)
#
# Run AFTER scripts/linux_setup.sh (static IP, firewall, port capabilities).
# Leave this running in a terminal (or background) while you cold power-cycle
# the STB. Watch /tmp/opencode/acs.log and /tmp/opencode/captive.log.
#
# Usage: ./start_stb_lab.sh
set -euo pipefail
cd "$(dirname "$0")"

mkdir -p /tmp/opencode

nohup python3 mock_acs.py           > /tmp/opencode/acs.log     2>&1 &
echo "[+] Mock ACS (TR-069 CWMP, ports 7443/8443/9443) — pid $!"
nohup python3 fota_captive_lab.py --mode ethernet > /tmp/opencode/captive.log 2>&1 &
echo "[+] Captive lab (DHCP 67, DNS 53, NTP 123, HTTP 80, HTTPS 443) — pid $!"

sleep 3
echo
echo "    ACS log:     tail -f /tmp/opencode/acs.log"
echo "    captive log: tail -f /tmp/opencode/captive.log"
echo
echo "  Success marker to watch for in acs.log:"
echo '    *** SUCCESS! STB ACCEPTED! ADB ENABLED! ***'
echo
echo "  Then: adb connect 192.168.50.2:5555   (accept the RSA prompt on the TV)"
echo "  NOTE: the first Inform alone is not enough on JHS boxes — after the flag is"
echo "  set, COLD power-cycle the STB once more so ADB :5555 actually opens."
echo
echo "  Stop the lab later with:  pkill -f mock_acs.py; pkill -f fota_captive_lab.py"
