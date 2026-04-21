#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  ./scripts/build_arm64_filters.sh [--src <splix-dir>] [--keep-build]

Options:
  --src <splix-dir>  Use an existing SpliX source tree
  --keep-build       Keep temporary build directory
USAGE
}

SRC_DIR=""
KEEP_BUILD=0
WORK_DIR=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --src)
      SRC_DIR="$2"
      shift 2
      ;;
    --keep-build)
      KEEP_BUILD=1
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

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

if [[ -z "$SRC_DIR" ]]; then
  WORK_DIR="$(mktemp -d)"
  SRC_DIR="$WORK_DIR/splix"
  git clone --depth 1 https://github.com/OpenPrinting/splix.git "$SRC_DIR"
fi

cleanup() {
  if [[ -n "$WORK_DIR" && $KEEP_BUILD -eq 0 ]]; then
    rm -rf "$WORK_DIR"
  fi
}
trap cleanup EXIT

make -C "$SRC_DIR" clean
make -C "$SRC_DIR" DISABLE_JBIG=1 \
  rastertoqpdl_LIBS='-lcups -lcupsimage -lpthread' \
  pstoqpdl_LIBS='-lcups -lcupsimage -lpthread'

install -d -m 755 "$BASE_DIR/bin"
install -m 755 "$SRC_DIR/optimized/rastertoqpdl" "$BASE_DIR/bin/rastertoqpdl"
install -m 755 "$SRC_DIR/optimized/pstoqpdl" "$BASE_DIR/bin/pstoqpdl"

ARCH_INFO="$(file "$BASE_DIR/bin/rastertoqpdl" "$BASE_DIR/bin/pstoqpdl")"
echo "$ARCH_INFO"
if ! echo "$ARCH_INFO" | grep -q 'arm64'; then
  echo "Build did not produce arm64 binaries" >&2
  exit 1
fi

echo "Updated arm64 filters in: $BASE_DIR/bin"
