#!/bin/bash
set -eu
root="$(cd "$(dirname "$0")/../.." && pwd)"
fixture="$(mktemp -d)"
trap 'rm -rf "$fixture"' EXIT
mkdir -p "$fixture/Scripts" "$fixture/MagicPaper"
cp "$root/Scripts/design_law_check.sh" "$fixture/Scripts/"
: > "$fixture/Scripts/design_law_allowlist.txt"
printf 'let x = 1\n' > "$fixture/MagicPaper/Fixture.swift"
/bin/bash "$fixture/Scripts/design_law_check.sh" > "$fixture/clean.log" 2>&1
if grep -q 'invalid shell option' "$fixture/clean.log"; then
  echo "FAIL: macOS Bash compatibility"; exit 1
fi
printf 'let x = Color(hex: 0x123456)\n' > "$fixture/MagicPaper/Fixture.swift"
if /bin/bash "$fixture/Scripts/design_law_check.sh" > "$fixture/violation.log" 2>&1; then
  echo "FAIL: violation returned success"; exit 1
fi
grep -q 'Fixture.swift' "$fixture/violation.log"
echo "PASS: clean and violation fixtures"
