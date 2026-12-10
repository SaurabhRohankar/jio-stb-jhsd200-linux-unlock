# AGENTS.md — Agent playbook: Jio JHS STB ADB unlock + debloat on Linux

This document is written so an AI coding agent (or a careful human) can execute
the whole workflow with no prior context. Follow the steps **in order**. Do not
skip the Warnings section.

Target hardware verified: **Jio JHSD200 v3 (Blue)**, build `STB-JHSD200-11.3.24`,
Android 11, Amlogic S905X2. The flow applies to JHS-family boxes
(JHSD200/JHSC200/JHSB200) on builds ≤ 11.3.46.

---

## 0. Hard rules — read before anything else

1. **Never disable `com.jio.tr069client`.** On JHS boxes it reads
   `persist.iwedia.tr.adb.state=1` at every cold boot and re-opens ADB `:5555`.
   Disabling it = losing ADB on next reboot = factory reset to recover.
2. **The STB must never reach the internet while the lab runs.** Our DNS answers
   every query with the lab IP, which enforces this automatically. Never bridge
   the Ethernet interface to the internet.
3. **Never flash anything** on this hardware. No Amlogic USB Burning Tool images,
   no v1 ROMs, no `dd` to block devices, no editing `/dev/block/env`. The JHS
   BootROM is password-locked; bricks are unrecoverable.
4. **Check the firmware build BEFORE starting.** If it is 11.4.5 or newer, the
   exploit is patched (eMudhra root CAs removed) — stop and report.
5. **Cold power-cycle means the 12V barrel plug.** The remote power button only
   suspends to RAM; TR-069 does not re-run.
6. Only work on hardware the user owns. Under Jio's subscriber T&Cs, bundled
   boxes remain Jio's property.
7. Everything here is reversible (`pm disable-user`, settings). If the box gets
   stuck in a TLS/retry loop, the fix is a factory reset + retry **during the
   initial setup wizard**, while the lab is running.

## 1. Pre-flight checks (agent: do these first, report results)

```bash
# 1a. Toolchain
python3 --version            # any 3.8+; no pip packages needed
adb version                  # platform-tools; install via distro package if missing

# 1b. Ethernet interface exists and cable is plugged into the STB
ip -br link                  # expect a state like UP / LOWER_UP, e.g. enp2s0

# 1c. Firmware build — MUST be ≤ 11.3.46 (this needs ADB or the offline USB trick)
#     If ADB is not yet enabled, ask the user to check visually:
#     Settings → Device Preferences → About → Build  (e.g. "STB-JHSD200-11.3.24")
#     If the launcher blocks Settings, use the USB trick: plug an empty USB stick,
#     open My Music → Settings → Eject USB → Internal Storage → Apps → Settings.
#     If build ≥ 11.4.5: STOP. Report that the box is patched.
```

## 2. One-time privileged setup (needs the user's sudo)

The agent cannot type the sudo password; hand the user exactly these lines
(substitute the interface name from step 1b), or run
`sudo scripts/linux_setup.sh <iface>`:

```bash
sudo ip addr replace 192.168.50.1/24 dev <iface>
sudo ip link set <iface> up
sudo ufw allow in on <iface>          # firewall open ONLY for the lab cable
sudo setcap 'cap_net_bind_service=+ep' "$(readlink -f "$(command -v python3)")"
```

The `setcap` lets Python bind DNS 53 / DHCP 67 / NTP 123 / HTTP 80 / HTTPS 443
without running as root. It survives reboots but is lost on python upgrades —
re-run then. Verify: `getcap $(readlink -f $(command -v python3))` shows
`cap_net_bind_service=ep`.

## 3. Start the lab

```bash
cd lab && ./start_stb_lab.sh
```

Verify all listeners exist (expected, on any address):

```bash
ss -lnup | grep -E ':53 |:67 |:123 '
ss -lntp | grep -E ':80 |:443 |:7443 |:8443 |:9443 '
```

Logs: `/tmp/opencode/acs.log` (TR-069) and `/tmp/opencode/captive.log`
(DHCP/DNS/NTP). Both must show "listening" lines and **no** `[...-ERR]`
"Address already in use" lines. If there are stale processes:
`pkill -f mock_acs.py; pkill -f fota_captive_lab.py` and restart.

## 4. Cold boot #1 — the Inform (flag write)

Tell the user: **pull the 12V barrel plug, wait 5 s, plug back in.** Then wait
~45 s and check the logs:

```bash
tail -40 /tmp/opencode/captive.log    # expect: "Sent ACK to 192.168.50.2", DNS queries
tail -40 /tmp/opencode/acs.log
```

Success marker in acs.log:

```
TLS ok 192.168.50.2:xxxxx [eMudhra]
<<< SetParameterValues (USBDebugging=true) ...
*** SUCCESS! STB ACCEPTED! ADB ENABLED! ***
```

Failure modes:
- `TLS ... [RILROOTCA]` instead of eMudhra: fine, the fallback chain was used.
- `SSLV3_ALERT_CERTIFICATE_UNKNOWN` / `unknown ca` from the box: firmware is
  11.4.5+ → stop (step 1c should have caught this).
- No DHCP ACK at all: cable/link problem — check `ip -br link`, reseat the cable.
- 401 digest loop: tr069client is in backoff from an earlier interrupted
  session → factory reset the box, keep the lab running, and let it Inform
  during the initial setup wizard.

## 5. Cold boot #2 — ADB actually opens

On JHS boxes the flag write alone does not start `adbd`; it starts when
`tr069client` reads the flag **at the next cold boot**. Our lab stays running,
so the boot Inform succeeds again. Tell the user to cold power-cycle once more,
then:

```bash
adb connect 192.168.50.2:5555
# → "failed to authenticate" is EXPECTED: an RSA authorization prompt is now on
#   the TV screen. Tell the user to accept it with the remote.
adb -s 192.168.50.2:5555 devices     # expect: device (not unauthorized)
```

Confirm identity + firmware:

```bash
adb -s 192.168.50.2:5555 shell getprop ro.build.display.id   # STB-JHSD200-11.3.24
adb -s 192.168.50.2:5555 shell getprop ro.build.version.security_patch
adb -s 192.168.50.2:5555 shell getprop persist.iwedia.tr.adb.state  # enabled
```

## 6. Debloat

```bash
cd .. && ./scripts/debloat_jhs.sh 192.168.50.2:5555
```

The script does backups → settings fixes → freezes 24 packages. Missing
packages just print an error — harmless. It never touches:
`com.jio.tr069client`, `com.jio.remote.btserver`, `com.iwedia.ledmanager`,
`com.iwedia.bluetoothconnectionservice`, `com.jio.controlcentre`,
`com.iwedia.resetservice`, `com.jio.universalsetup`, `com.iwedia.tvinput`,
`com.media.jio.sso.stb`, `com.android.app.jio.voiceassist` (remote mic),
`com.android.tv.settings`.

## 7. Launcher swap (optional)

```bash
./scripts/build_cleanyourtv_launcher.sh 192.168.50.2:5555
```

Requires JDK 17–22 (`JAVA_HOME`) and `ANDROID_HOME` (platform 34 + build-tools
34 auto-install if licenses accepted). The script installs the open-source
CleanYourTV launcher, disables the stock launcher
(`com.iwedia.ui.rjio.launcher.reliance`), and sets home. Verify by screenshot:

```bash
adb -s 192.168.50.2:5555 shell input keyevent KEYCODE_HOME; sleep 3
adb -s 192.168.50.2:5555 shell screencap -p /sdcard/h.png
adb -s 192.168.50.2:5555 pull /sdcard/h.png /tmp/opencode/h.png
```

## 8. Cleanup

```bash
pkill -f mock_acs.py; pkill -f fota_captive_lab.py   # stop servers
# Optionally undo the privileged setup:
sudo ufw delete allow in on <iface>
sudo ip addr del 192.168.50.1/24 dev <iface>
```

Then the user moves the STB to their home network (router LAN or Wi-Fi) and
adds a DNS sinkhole on the router for: `acs.oss.jio.com`, `tr069.jio.com`,
`jiodeviceheartbeat-v4.jio.com`, `jiodeviceheartbeat-v6.jio.com`. This does NOT
break ADB (that is driven by the local flag, not the network).

## 9. Recovery reference

- Undo debloat: `./scripts/restore_jhs.sh <ip:port>`
- After a factory reset: ADB is off and the exploit window re-opens. Start the
  lab BEFORE the box reaches the internet, cold-boot it, and complete the
  wizard while the lab is running — then ADB is enabled again on the first
  boot. Never factory reset while the box is online (a background FOTA could
  jump it to 11.4.5 and lock the exploit out permanently).
- If ADB keys expire (you skipped the settings fix): re-run the lab, cold-boot
  twice, re-authorize.
