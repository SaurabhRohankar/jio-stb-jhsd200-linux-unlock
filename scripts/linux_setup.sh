#!/usr/bin/env bash
# linux_setup.sh — one-time privileged setup for the STB unlock lab (Linux)
#
# Needs root. Run with: sudo ./linux_setup.sh [ETHERNET_IFACE]
# Default interface: enp2s0 (check yours with: ip -br link)
#
# What it does:
#   1. Static IP 192.168.50.1/24 on the Ethernet interface (the lab's address)
#   2. ufw allow for traffic arriving on that interface only (lab stays private)
#   3. cap_net_bind_service on python3 so the lab can bind ports 53/67/123/80/443
#      without running as root
set -euo pipefail

IFACE="${1:-enp2s0}"
LAB_IP="192.168.50.1"

if [ "$EUID" -ne 0 ]; then echo "Run me with sudo: sudo ./linux_setup.sh $IFACE"; exit 1; fi

echo "[1/4] Link state of $IFACE:"
ip -br link show "$IFACE"

echo "[2/4] Adding $LAB_IP/24 to $IFACE ..."
ip addr replace "$LAB_IP/24" dev "$IFACE"
ip link set "$IFACE" up

echo "[3/4] Firewall: allowing inbound traffic on $IFACE only ..."
if command -v ufw >/dev/null; then
  ufw allow in on "$IFACE" comment 'STB unlock lab'
else
  echo "  (ufw not found — skipping. If your firewall blocks the lab, open it manually.)"
fi

echo "[4/4] Granting python3 the ability to bind privileged ports (<1024) ..."
PY="$(readlink -f "$(command -v python3)")"
setcap 'cap_net_bind_service=+ep' "$PY"
getcap "$PY"

echo
echo "[+] Setup complete."
echo "    NOTE: the setcap survives reboots but is lost if your python3 is upgraded"
echo "    — just re-run this script then."
echo "    Next: plug the STB's LAN port into $IFACE and run ../lab/start_stb_lab.sh"
