# NOTICE — upstream projects

This repository packages and lightly adapts work published by these projects.
All credit for the exploit technique and the original tooling belongs to them.

- **krishnasen2401/jiostb** (MIT) — the TR-069 mock ACS (`lab/mock_acs.py`,
  the certificate chains in `lab/*.pem`) and the captive lab
  (`lab/fota_captive_lab.py`, `lab/captive_lab.py`) originate from this
  toolkit's `original_repo/` and root. Our only modifications are in
  `lab/fota_captive_lab.py`: the DHCP reply target (subnet broadcast) and
  `FAKE_ACS_IP` (lab IP instead of the Windows alias trick), both needed to
  run on Linux natively.
- **ilikechocopies/sideload-jiostb**, **jadedFella/jhsc200-sideload**,
  **Ferro-Foundry/FerroSTB**, **mayankwadhwani/jiostb-unlock** — documentation,
  the JHS eMudhra technique, and reference workflows consulted while building
  and auditing this one.
- **Gathin23/cleanyourtv** (MIT) — the optional open-source launcher built by
  `scripts/build_cleanyourtv_launcher.sh`. That project is cloned at build
  time; nothing from it is redistributed here.
- The eMudhra intermediate CA private keys recoverable from public
  certificates were disclosed publicly in October 2026 by independent
  researchers; `forged_chain.pem` is a chain minted from that disclosed
  material, used to speak to hardware that trusts it by design of its own
  trust store.

If you reuse this repo, keep this notice and the upstream licenses.
