#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:-2.1.0-arm64}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
DIST_DIR="$BASE_DIR/dist"
STAGE_DIR="$DIST_DIR/pkg_stage"
ROOT_DIR="$STAGE_DIR/root"
SCRIPTS_DIR="$STAGE_DIR/scripts"
PKG_PATH="$DIST_DIR/Samsung_SCX4200_arm64_print_scan_${VERSION}.pkg"

rm -rf "$STAGE_DIR"
install -d -m 755 \
  "$ROOT_DIR/Library/Printers/Samsung/SCX4200/filter" \
  "$ROOT_DIR/Library/Printers/Samsung/SCX4200/ppd" \
  "$ROOT_DIR/Library/Printers/Samsung/SCX4200/scripts" \
  "$ROOT_DIR/Library/Printers/Samsung/SCX4200/docs" \
  "$ROOT_DIR/Library/Printers/PPDs/Contents/Resources" \
  "$SCRIPTS_DIR"

install -m 755 "$BASE_DIR/bin/rastertoqpdl" "$ROOT_DIR/Library/Printers/Samsung/SCX4200/filter/rastertoqpdl"
install -m 755 "$BASE_DIR/bin/pstoqpdl" "$ROOT_DIR/Library/Printers/Samsung/SCX4200/filter/pstoqpdl"
install -m 644 "$BASE_DIR/ppd/Samsung_SCX-4200.arm64.ppd" "$ROOT_DIR/Library/Printers/Samsung/SCX4200/ppd/Samsung_SCX-4200.ppd"
gzip -c "$BASE_DIR/ppd/Samsung_SCX-4200.arm64.ppd" > "$ROOT_DIR/Library/Printers/PPDs/Contents/Resources/Samsung SCX-4200.gz"
chmod 644 "$ROOT_DIR/Library/Printers/PPDs/Contents/Resources/Samsung SCX-4200.gz"
install -m 755 "$BASE_DIR/scripts/setup_scx4200_scanner.sh" "$ROOT_DIR/Library/Printers/Samsung/SCX4200/scripts/setup_scx4200_scanner.sh"
install -m 755 "$BASE_DIR/scripts/test_scx4200_scanner.sh" "$ROOT_DIR/Library/Printers/Samsung/SCX4200/scripts/test_scx4200_scanner.sh"
install -m 755 "$BASE_DIR/scripts/scan_scx4200.sh" "$ROOT_DIR/Library/Printers/Samsung/SCX4200/scripts/scan_scx4200.sh"
install -m 755 "$BASE_DIR/scripts/fix_scx4200_scanner.sh" "$ROOT_DIR/Library/Printers/Samsung/SCX4200/scripts/fix_scx4200_scanner.sh"
install -m 644 "$BASE_DIR/README.md" "$ROOT_DIR/Library/Printers/Samsung/SCX4200/docs/README.md"
install -m 644 "$BASE_DIR/SCANNING_NOTES.md" "$ROOT_DIR/Library/Printers/Samsung/SCX4200/docs/SCANNING_NOTES.md"

cat > "$SCRIPTS_DIR/postinstall" <<'POSTINSTALL'
#!/usr/bin/env bash
set -euo pipefail

BASE="/Library/Printers/Samsung/SCX4200"
NOTE_FILE="$BASE/SCANNER_SETUP.txt"

ensure_uncommented_line() {
  local file="$1"
  local regex="$2"
  local line="$3"
  if grep -Eq "^[[:space:]]*#?[[:space:]]*${regex}[[:space:]]*$" "$file"; then
    sed -i '' -E "s|^[[:space:]]*#?[[:space:]]*${regex}[[:space:]]*$|${line}|g" "$file"
  else
    printf '\n%s\n' "$line" >> "$file"
  fi
}

launchctl kickstart -k system/org.cups.cupsd >/dev/null 2>&1 || true

CONFIGURED_SCANNER=0
for prefix in /opt/homebrew /usr/local; do
  SANE_ETC_DIR="$prefix/etc/sane.d"
  DLL_CONF="$SANE_ETC_DIR/dll.conf"
  XEROX_CONF="$SANE_ETC_DIR/xerox_mfp.conf"

  if [[ -d "$SANE_ETC_DIR" && -f "$DLL_CONF" ]]; then
    [[ -f "$XEROX_CONF" ]] || printf '%s\n' 'usb 0x04e8 0x341b' > "$XEROX_CONF"
    ensure_uncommented_line "$DLL_CONF" "xerox_mfp" "xerox_mfp"
    ensure_uncommented_line "$XEROX_CONF" "usb[[:space:]]+0x04e8[[:space:]]+0x341b" "usb 0x04e8 0x341b"
    CONFIGURED_SCANNER=1
    break
  fi
done

if [[ $CONFIGURED_SCANNER -eq 1 ]]; then
  cat > "$NOTE_FILE" <<'NOTE'
Printing is installed.
Scanner support was auto-configured for SANE xerox_mfp (SCX-4200 USB 04e8:341b).

Test scanning:
  /Library/Printers/Samsung/SCX4200/scripts/test_scx4200_scanner.sh
NOTE
else
  cat > "$NOTE_FILE" <<'NOTE'
Printing is installed.
Scanner scripts are installed, but SANE backend files were not auto-configured.

To enable scanning:
1) Install Homebrew sane-backends
2) Run:
   /Library/Printers/Samsung/SCX4200/scripts/setup_scx4200_scanner.sh
3) Test:
   /Library/Printers/Samsung/SCX4200/scripts/test_scx4200_scanner.sh
4) One-shot fixer:
   /Library/Printers/Samsung/SCX4200/scripts/fix_scx4200_scanner.sh
NOTE
fi

exit 0
POSTINSTALL
chmod 755 "$SCRIPTS_DIR/postinstall"

pkgbuild \
  --root "$ROOT_DIR" \
  --scripts "$SCRIPTS_DIR" \
  --identifier "com.samsung.scx4200.arm64" \
  --version "$VERSION" \
  "$PKG_PATH"

rm -rf "$STAGE_DIR"

echo "Created package: $PKG_PATH"
