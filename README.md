# Jio STB JHS-series Unlock & Debloat — Linux Lab

Reproducible, fully **offline** ADB unlock and debloat for **Jio hybrid JHS
set-top boxes** (verified on **JHSD200 v3**, build `STB-JHSD200-11.3.24`,
Amlogic S905X2 "franklin", Android 11) using a plain **Linux laptop**, one
Ethernet cable, and Python. No bootloader unlock, no flashing, no root — the
box stays green-verified and a factory reset reverts everything.

This is a packaging of work originally published by others (see
[NOTICE.md](NOTICE.md)); the changes here are the two Linux fixes needed to run
`jiostb`'s Windows-oriented lab natively:

1. `lab/fota_captive_lab.py` — DHCP replies sent to subnet broadcast
   (`192.168.50.255`) instead of `255.255.255.255`, which Linux routes out the
   default (Wi-Fi) interface, never reaching the STB.
2. `lab/fota_captive_lab.py` — `FAKE_ACS_IP` set to the lab's own IP
   (`192.168.50.1`). The original hardcodes `49.44.112.10`, which only worked on
   Windows because the batch script aliases that IP onto the adapter.

## Contents

| Path | What it is |
|---|---|
| `lab/mock_acs.py` | Offline TR-069/CWMP ACS. Accepts the STB's Inform, answers `200 OK`, pushes `Device.JioSTB.USB.USBDebugging=true` (valid to 2037). Speaks TLS with the forged eMudhra chain, falls back to RILROOTCA. |
| `lab/forged_chain.pem` | Leaf + compromised eMudhra intermediate (public key-recovery disclosure, Oct 2026). Trusted by JHS boxes via the system store. |
| `lab/acs_chain.pem` | RILROOTCA fallback chain (JMS-style boxes). |
| `lab/fota_captive_lab.py` | DHCP/DNS/NTP/captive-portal responder. Gives the STB `192.168.50.2`, resolves **every** domain to the lab (total air-gap), fakes NTP time, passes Google connectivity checks, forges Jio's FTTH netcheck token. |
| `lab/captive_lab.py` | Helper module used by the above. |
| `lab/start_stb_lab.sh` | Starts both servers, points you at the logs. |
| `scripts/linux_setup.sh` | One-time privileged setup (static IP, ufw rule, port capabilities). |
| `scripts/debloat_jhs.sh` | Stage-1 debloat (backups + settings fixes + 24 packages frozen). |
| `scripts/restore_jhs.sh` | Undoes the debloat. |
| `scripts/build_cleanyourtv_launcher.sh` | Builds the open-source CleanYourTV launcher, installs it, makes it home, disables the stock Jio launcher. |
| `AGENTS.md` | Step-by-step playbook written for AI coding agents (or a human following along). |

## Requirements

- Linux laptop with an Ethernet port (or USB-Ethernet adapter)
- Python 3 (stdlib only — no pip packages), `adb`, `git`
- sudo (three one-time commands)
- JDK 17–22 + Android SDK (only for the launcher step; AGP auto-installs platform 34)
- The STB's firmware must be **≤ 11.3.46**. Check offline first — see AGENTS.md step 1.

## Quick start

```bash
sudo scripts/linux_setup.sh            # static IP + firewall + capabilities
cd lab && ./start_stb_lab.sh           # start the lab
# → pull the STB's 12V plug, wait 5 s, plug back in (do this TWICE, see AGENTS.md)
adb connect 192.168.50.2:5555          # accept the RSA prompt on the TV
cd .. && ./scripts/debloat_jhs.sh      # debloat
./scripts/build_cleanyourtv_launcher.sh  # optional: open-source home screen
```

## Safety

- The STB never touches the internet during the lab: our DNS answers every
  query with the laptop's IP, so no FOTA can run while you work.
- **Never** disable `com.jio.tr069client` on JHS — it re-enables ADB at every
  cold boot. Disable it and you need a factory reset to recover.
- Do not flash anything on this hardware (v1 Amlogic Android 9 images hard-brick
  JioOS 2.0 boxes; the JHS BootROM is password-locked).
- Use only on hardware you own. Lease/rental boxes remain Jio's property.
