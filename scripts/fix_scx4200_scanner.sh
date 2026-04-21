#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Step 1/3: Installing/configuring SANE backend"
"$SCRIPT_DIR/setup_scx4200_scanner.sh"

echo
echo "Step 2/3: Running scanner diagnostics"
"$SCRIPT_DIR/test_scx4200_scanner.sh"

echo
echo "Step 3/3: Next action"
echo "If a xerox_mfp device appears above, run:"
echo "  $SCRIPT_DIR/scan_scx4200.sh --output ./scan-test.pnm"
