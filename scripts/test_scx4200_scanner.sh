#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  ./scripts/test_scx4200_scanner.sh [--debug]

Options:
  --debug    Enable SANE xerox_mfp debug output.
USAGE
}

DEBUG=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --debug)
      DEBUG=1
      shift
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

resolve_binary() {
  local name="$1"
  if command -v "$name" >/dev/null 2>&1; then
    command -v "$name"
    return 0
  fi
  local prefix
  prefix="$("$BREW_BIN" --prefix 2>/dev/null || true)"
  [[ -n "$prefix" && -x "$prefix/bin/$name" ]] && { echo "$prefix/bin/$name"; return 0; }
  local sane_prefix
  sane_prefix="$("$BREW_BIN" --prefix sane-backends 2>/dev/null || true)"
  [[ -n "$sane_prefix" && -x "$sane_prefix/bin/$name" ]] && { echo "$sane_prefix/bin/$name"; return 0; }
  return 1
}

SCANIMAGE="$(resolve_binary scanimage || true)"
FIND_SCANNER="$(resolve_binary sane-find-scanner || true)"

if [[ -z "$SCANIMAGE" || -z "$FIND_SCANNER" ]]; then
  echo "scanimage/sane-find-scanner not found." >&2
  echo "Run ./scripts/setup_scx4200_scanner.sh first." >&2
  exit 1
fi

echo "USB check (system_profiler):"
system_profiler SPUSBDataType | grep -Ei 'samsung|scx|printer|scanner' || true

echo
echo "sane-find-scanner:"
"$FIND_SCANNER" || true

echo
echo "scanimage -L:"
if [[ $DEBUG -eq 1 ]]; then
  SANE_DEBUG_XEROX_MFP=4 "$SCANIMAGE" -L || true
else
  "$SCANIMAGE" -L || true
fi

echo
echo "If you see a device name containing 'xerox_mfp', scanning backend is active."
