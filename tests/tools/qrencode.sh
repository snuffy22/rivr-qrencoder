#!/bin/sh
# rivr - the cases of tests/tools/qrencode.rv
# Copyright (C) 2026 René Rebe <rene@exactco.de>
# SPDX-License-Identifier: GPL-2.0-only
set -eu
export LC_ALL=C
d=$1
mkdir -p "$d"
trap 'rm -rf "$d"' EXIT

# Fingerprints cover the entire ANSIUTF8 stream, including the quiet zone.
# Expected matrices come from Nayuki's C encoder with automatic masking and
# the requested correction level.
check() {
    label=$1
    shift
    "$PROG" "$@" > "$d/out"
    printf '%s ' "$label"
    cksum < "$d/out"
}

reject() {
    label=$1
    shift
    status=0
    "$PROG" "$@" > "$d/out" 2> "$d/err" || status=$?
    test ! -s "$d/out"
    printf '%s exit %s\n' "$label" "$status"
    head -n 1 "$d/err"
}

check 'alphanumeric argument' -t ANSIUTF8 -o - 'HELLO WORLD'
printf 'HELLO WORLD' | check 'alphanumeric stdin' --type=ansiutf8 --output=-
check 'numeric argument' 012345678901234567890123456789
printf 'hello world\n' | check 'stdin preserves newline'
check 'UTF-8 argument' --level=q 'Grüße 世界'
printf 'one\000two\377\n' | check 'binary stdin' -l H
check 'dash argument' -l M -- -option

"$PROG" -o "$d/saved" saved > "$d/out"
test ! -s "$d/out"
printf 'file output '
cksum < "$d/saved"

awk 'BEGIN { for (i = 0; i < 200; i++) printf "a" }' | check 'version information'
awk 'BEGIN { for (i = 0; i < 7089; i++) printf "7" }' | check 'maximum numeric input'
awk 'BEGIN { for (i = 0; i < 7090; i++) printf "7" }' | reject 'oversize stdin'
awk 'BEGIN { for (i = 0; i < 2954; i++) printf "a" }' | reject 'oversize byte segment'
reject 'empty stdin' < /dev/null
reject 'extra operand' first second
reject 'invalid format' -t PNG example
reject 'invalid level' -l X example
