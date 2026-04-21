# Samsung SCX-4200 arm64 Driver Refactor (macOS 26+)

The original `Samsung SPL2 Installer.app` in this folder is a 32-bit PPC/i386 VISE installer, so it cannot run on modern macOS/Apple Silicon.

This refactor replaces the legacy installer with:
- Native arm64 CUPS filters (`rastertoqpdl`, `pstoqpdl`) built from OpenPrinting SpliX
- A patched SCX-4200 PPD that points to a writable modern path:
  `/Library/Printers/Samsung/SCX4200/filter/rastertoqpdl`
- Install/uninstall/package scripts for current macOS
- Scanner setup scripts using SANE (`xerox_mfp` backend path for SCX-4200)

## Contents

- `bin/` arm64 filter binaries
- `ppd/Samsung_SCX-4200.arm64.ppd` patched PPD
- `scripts/install_scx4200.sh` install files (and optionally create queue)
- `scripts/uninstall_scx4200.sh` uninstall files (and optionally remove queue)
- `scripts/build_arm64_filters.sh` rebuild binaries from upstream SpliX
- `scripts/build_pkg.sh` build an installable `.pkg`
- `scripts/setup_scx4200_scanner.sh` install/configure SANE scanner support
- `scripts/test_scx4200_scanner.sh` scanner diagnostics
- `scripts/scan_scx4200.sh` perform a test scan to file
- `scripts/fix_scx4200_scanner.sh` one-shot scanner repair flow

## Install

From this directory:

```bash
sudo ./scripts/install_scx4200.sh
```

Optional queue creation:

```bash
sudo ./scripts/install_scx4200.sh \
  --queue SCX4200 \
  --uri 'usb://Samsung/SCX-4200?serial=YOUR_SERIAL'
```

Find URIs with:

```bash
lpinfo -v
```

## Build a macOS package

```bash
./scripts/build_pkg.sh
```

Output package:

- `dist/Samsung_SCX4200_arm64_print_scan_2.1.0-arm64.pkg` (version suffix may vary)
- Includes print driver files and scanner scripts/docs in one installer.

## Rebuild filters from source

```bash
./scripts/build_arm64_filters.sh
```

Notes:
- SpliX is built with `DISABLE_JBIG=1` (no `libjbig` dependency on macOS).
- Build uses explicit CUPS link flags (`-lcups -lcupsimage`).

## Uninstall

```bash
sudo ./scripts/uninstall_scx4200.sh
```

Optional queue removal:

```bash
sudo ./scripts/uninstall_scx4200.sh --queue SCX4200
```

## Scanner Support (SCX-4200)

This project's printing support is independent from scanning.

For scanning on modern macOS/arm64, use the SANE path in this bundle:

```bash
./scripts/setup_scx4200_scanner.sh
./scripts/test_scx4200_scanner.sh
./scripts/scan_scx4200.sh --output ./scan-test.pnm
# or run the one-shot fixer:
./scripts/fix_scx4200_scanner.sh
```

Notes:
- SCX-4200 scanning is handled by SANE `xerox_mfp` backend (`USB 04e8:341b`).
- `setup_scx4200_scanner.sh` installs `sane-backends` (Homebrew) if needed and ensures `xerox_mfp` is enabled in SANE config.
- This does not create Apple ICA/Image Capture native support; it enables SANE-based scanning tools.
- If Homebrew permissions are broken on your machine, fix those first so `sane-backends` can install.
- If `xcode-select` reports invalid `/Library/Developer/CommandLineTools`, repair CLT first (`xcode-select --install`), then rerun scanner setup.
- The `.pkg` auto-configures scanner backend only when an existing SANE config directory is detected (`/opt/homebrew/etc/sane.d` or `/usr/local/etc/sane.d`).
- Scanner scripts no longer depend on `rg`; they use standard macOS tools (`grep`, `sed`, `perl`).
