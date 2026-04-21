#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  ./scripts/scan_scx4200.sh --output <file.pnm> [--device <sane-device>] [--resolution <dpi>] [--mode Gray|Color]

Examples:
  ./scripts/scan_scx4200.sh --output ./scan-test.pnm
  ./scripts/scan_scx4200.sh --device 'xerox_mfp:libusb:001:005' --resolution 300 --mode Gray --output ./page1.pnm
USAGE
}

OUTPUT=""
DEVICE=""
RESOLUTION="300"
MODE="Gray"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --output)
      OUTPUT="$2"
      shift 2
      ;;
    --device)
      DEVICE="$2"
      shift 2
      ;;
    --resolution)
      RESOLUTION="$2"
      shift 2
      ;;
    --mode)
      MODE="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage
      exit 1
      ;;
  esac
done

if [[ -z "$OUTPUT" ]]; then
  echo "--output is required" >&2
  usage
  exit 1
fi

find_brew() {
  for candidate in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    [[ -x "$candidate" ]] && { echo "$candidate"; return 0; }
  done
  command -v brew >/dev/null 2>&1 && command -v brew && return 0
  return 1
}

BREW_BIN="$(find_brew || true)"
if [[ -z "$BREW_BIN" ]]; then
  echo "Homebrew not found." >&2
  exit 1
fi

resolve_scanimage() {
  if command -v scanimage >/dev/null 2>&1; then
    command -v scanimage
    return 0
  fi
  local prefix
  prefix="$("$BREW_BIN" --prefix 2>/dev/null || true)"
  [[ -n "$prefix" && -x "$prefix/bin/scanimage" ]] && { echo "$prefix/bin/scanimage"; return 0; }
  local sane_prefix
  sane_prefix="$("$BREW_BIN" --prefix sane-backends 2>/dev/null || true)"
  [[ -n "$sane_prefix" && -x "$sane_prefix/bin/scanimage" ]] && { echo "$sane_prefix/bin/scanimage"; return 0; }
  return 1
}

SCANIMAGE="$(resolve_scanimage || true)"
if [[ -z "$SCANIMAGE" ]]; then
  echo "scanimage not found. Run ./scripts/setup_scx4200_scanner.sh first." >&2
  exit 1
fi

if [[ -z "$DEVICE" ]]; then
  DEVICE="$("$SCANIMAGE" -L 2>/dev/null | sed -n "s/^device '\([^']*\)'.*/\1/p" | grep -m1 'xerox_mfp' || true)"
fi

if [[ -z "$DEVICE" ]]; then
  echo "No xerox_mfp scanner device found." >&2
  echo "Run ./scripts/test_scx4200_scanner.sh and pass --device explicitly if needed." >&2
  exit 1
fi

echo "Scanning from device: $DEVICE"
"$SCANIMAGE" --device-name "$DEVICE" --resolution "$RESOLUTION" --mode "$MODE" --format=pnm > "$OUTPUT"

echo "Wrote: $OUTPUT"
