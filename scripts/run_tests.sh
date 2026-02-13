#!/bin/sh
set -e

if command -v busted >/dev/null 2>&1; then
  busted -o utfTerminal tests
  exit 0
fi

echo "busted not found. Install it with: luarocks install busted" 1>&2
exit 1
