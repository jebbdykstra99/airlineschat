#!/usr/bin/env bash
# Sign-in check (Aegis K1 notes 2/3): factory-signin.js must be the pinned strict-guard copy.
# Fails (exit 1) if the sha256 differs from the pin, if a plain `if (host.setPendingName)`
# guard (no typeof) is present, or if fewer than 2 strict typeof guards are present.
set -euo pipefail

PINNED_SHA256="73756b9bbc77373148e5a68757f60dd70aa77820fd2a727e0178965b70110a7b"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FILE="$ROOT/factory-signin.js"
fail=0

if [ ! -f "$FILE" ]; then
  echo "FAIL: factory-signin.js not found at $FILE"
  exit 1
fi

actual="$(sha256sum "$FILE" | cut -d' ' -f1)"
if [ "$actual" != "$PINNED_SHA256" ]; then
  echo "FAIL: factory-signin.js sha256 $actual != pinned $PINNED_SHA256"
  fail=1
else
  echo "OK: factory-signin.js sha256 matches pin"
fi

plain="$(grep -cF 'if (host.setPendingName)' "$FILE" || true)"
if [ "$plain" -ne 0 ]; then
  echo "FAIL: $plain plain 'if (host.setPendingName)' guard(s) without typeof"
  fail=1
else
  echo "OK: no plain 'if (host.setPendingName)' guards"
fi

strict="$(grep -cF "typeof host.setPendingName === 'function'" "$FILE" || true)"
if [ "$strict" -lt 2 ]; then
  echo "FAIL: only $strict strict typeof host.setPendingName guard(s); need 2"
  fail=1
else
  echo "OK: $strict strict typeof host.setPendingName guards"
fi

# Juno K2: every `uses:` line in .github/workflows/signin-check.yml must end in @<40 lowercase hex>
# (a full commit SHA); an optional trailing comment is allowed. @main, @v4, branches and short SHAs fail.
WF="$ROOT/.github/workflows/signin-check.yml"
if [ ! -f "$WF" ]; then
  echo "FAIL: $WF not found"
  fail=1
else
  uses_total="$(grep -cE '^[[:space:]]*(-[[:space:]]+)?uses:' "$WF" || true)"
  unpinned="$(grep -nE '^[[:space:]]*(-[[:space:]]+)?uses:' "$WF" | grep -vE '@[0-9a-f]{40}([[:space:]]+#.*)?[[:space:]]*$' || true)"
  if [ "$uses_total" -eq 0 ]; then
    echo "FAIL: no uses: lines found in signin-check.yml"
    fail=1
  elif [ -n "$unpinned" ]; then
    echo "FAIL: uses: line(s) in signin-check.yml not pinned to a full 40-hex commit SHA:"
    echo "$unpinned"
    fail=1
  else
    echo "OK: all $uses_total uses: line(s) in signin-check.yml pinned to a full commit SHA"
  fi
fi

if [ "$fail" -ne 0 ]; then
  echo "signin_check: FAILED"
  exit 1
fi
echo "signin_check: PASSED"
