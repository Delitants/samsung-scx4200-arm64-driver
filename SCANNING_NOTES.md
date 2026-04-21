# SCX-4200 Scanning Notes (macOS arm64)

This bundle enables printing directly and provides a modern scanning path through SANE.

## Why SANE

The old Samsung Mac installer is 32-bit and cannot run on modern macOS.
For scanning, current SANE backends still include SCX-4200 support through the `xerox_mfp` backend.

In sane-backends 1.4.0 source:
- `backend/xerox_mfp.conf.in` includes `usb 0x04e8 0x341b` for `Samsung SCX-4200 Series`
- `doc/descriptions/xerox_mfp.desc` includes SCX-4200 model and USB ID

## What this project does

- `scripts/setup_scx4200_scanner.sh`
  - Installs `sane-backends` via Homebrew (unless `--skip-install`)
  - Ensures `xerox_mfp` backend is enabled in `dll.conf`
  - Ensures SCX-4200 USB ID is present in `xerox_mfp.conf`
- `scripts/test_scx4200_scanner.sh`
  - Runs USB and SANE detection checks
- `scripts/scan_scx4200.sh`
  - Performs a scan to a `.pnm` file
- `scripts/fix_scx4200_scanner.sh`
  - Runs setup + diagnostics in one command

Package install path for these scanner scripts:

- `/Library/Printers/Samsung/SCX4200/scripts/`

## Limitations

- This does not provide Apple ICA/Image Capture native vendor support.
- It targets SANE-compatible scanning tools (`scanimage`, `xsane`, or apps integrating SANE).
- SANE tooling (`sane-backends`) still needs to exist on the machine (the scripts can install/configure it via Homebrew).
