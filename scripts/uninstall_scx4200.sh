#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  sudo ./scripts/uninstall_scx4200.sh [--root <path>] [--queue <name>]

Options:
  --root <path>   Uninstall from alternate root (default: /)
  --queue <name>  Optional CUPS queue to remove
USAGE
}

ROOT="/"
QUEUE_NAME=""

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

TARGET_BASE="$ROOT/Library/Printers/Samsung/SCX4200"
TARGET_PPD_GZ="$ROOT/Library/Printers/PPDs/Contents/Resources/Samsung SCX-4200.gz"

if [[ "$ROOT" == "/" ]] && [[ -n "$QUEUE_NAME" ]]; then
  lpadmin -x "$QUEUE_NAME" || true
fi

rm -f "$TARGET_PPD_GZ"
rm -rf "$TARGET_BASE"

if [[ "$ROOT" == "/" ]]; then
  launchctl kickstart -k system/org.cups.cupsd >/dev/null 2>&1 || true
fi

echo "Removed SCX-4200 arm64 driver files from: $TARGET_BASE"
if [[ -n "$QUEUE_NAME" ]]; then
  echo "Removed queue: $QUEUE_NAME"
fi
