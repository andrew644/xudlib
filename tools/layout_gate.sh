#!/usr/bin/env bash
# xud/math's records, byte for byte, against the same records in C.
#
# design/06 §6.1: these records are what gets memcpy'd into a staging buffer.
# A record that pads differently from C is not a type error, it is the wrong
# frame, so the comparison is the test: cc compiles the C spelling, duxc the
# Dux one, and the two outputs have to agree line for line.
set -euo pipefail

cd "$(dirname "$0")/.."

export DUX_STDLIB=${DUX_STDLIB:-$HOME/repos/duxlang}
PATH="$HOME/bin:$PATH"

CC=${CC:-cc}
OUT=${TMPDIR:-/tmp}/xud-layout-$$
mkdir -p "$OUT"
trap 'rm -rf "$OUT"' EXIT

"$CC" -std=c11 -Wall -Wextra -o "$OUT/c_layout" tests/layout/c_layout.c
"$OUT/c_layout" > "$OUT/c.txt"

duxc run tests/layout/dux_layout.dux > "$OUT/dux.txt"

if diff -u "$OUT/c.txt" "$OUT/dux.txt"; then
    echo "  $(wc -l < "$OUT/c.txt" | tr -d ' ') records match C"
    exit 0
fi

echo "xud/math's layout does not match C — see the diff above" >&2
exit 1
