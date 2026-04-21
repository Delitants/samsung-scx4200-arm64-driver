#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  sudo ./scripts/install_scx4200.sh [--root <path>] [--queue <name> --uri <device-uri>]

Options:
  --root <path>   Install into an alternate root (default: /)
  --queue <name>  Optional CUPS queue name to create/update
  --uri <uri>     Device URI for the queue (required when --queue is used)

Examples:
  sudo ./scripts/install_scx4200.sh
  sudo ./scripts/install_scx4200.sh --queue SCX4200 --uri 'usb://Samsung/SCX-4200?serial=1234'
USAGE
}

ROOT="/"
QUEUE_NAME=""
DEVICE_URI=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --root)
      ROOT="$2"
      shift 2
      ;;
    --queue)
      QUEUE_NAME="$2"
      shift 2
      ;;
    --uri)
      DEVICE_URI="$2"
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

if [[ -n "$QUEUE_NAME" && -z "$DEVICE_URI" ]]; then
  echo "--uri is required when --queue is provided" >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

FILTER_SRC_DIR="$BASE_DIR/bin"
PPD_SRC="$BASE_DIR/ppd/Samsung_SCX-4200.arm64.ppd"

TARGET_BASE="$ROOT/Library/Printers/Samsung/SCX4200"
TARGET_FILTER_DIR="$TARGET_BASE/filter"
TARGET_PPD_DIR="$TARGET_BASE/ppd"
SYSTEM_PPD_DIR="$ROOT/Library/Printers/PPDs/Contents/Resources"
TARGET_PPD="$TARGET_PPD_DIR/Samsung_SCX-4200.ppd"
TARGET_PPD_GZ="$SYSTEM_PPD_DIR/Samsung SCX-4200.gz"

install -d -m 755 "$TARGET_FILTER_DIR" "$TARGET_PPD_DIR" "$SYSTEM_PPD_DIR"
install -m 755 "$FILTER_SRC_DIR/rastertoqpdl" "$TARGET_FILTER_DIR/rastertoqpdl"
install -m 755 "$FILTER_SRC_DIR/pstoqpdl" "$TARGET_FILTER_DIR/pstoqpdl"
install -m 644 "$PPD_SRC" "$TARGET_PPD"
gzip -c "$PPD_SRC" > "$TARGET_PPD_GZ"
chmod 644 "$TARGET_PPD_GZ"

if [[ "$ROOT" == "/" ]] && [[ -n "$QUEUE_NAME" ]]; then
  lpadmin -p "$QUEUE_NAME" -E -v "$DEVICE_URI" -P "$TARGET_PPD"
fi

if [[ "$ROOT" == "/" ]]; then
  launchctl kickstart -k system/org.cups.cupsd >/dev/null 2>&1 || true
fi

echo "Installed SCX-4200 arm64 driver files to: $TARGET_BASE"
if [[ -n "$QUEUE_NAME" ]]; then
  echo "Configured queue: $QUEUE_NAME"
fi
