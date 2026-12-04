#!/usr/bin/env bash
set -u
missing=0
for cmd in git lb debootstrap mksquashfs xorriso wget sha256sum python3; do
    if command -v "$cmd" >/dev/null 2>&1; then
        printf '[OK] %-14s %s\n' "$cmd" "$(command -v "$cmd")"
    else
        printf '[MISSING] %s\n' "$cmd" >&2
        missing=1
    fi
done
exit "$missing"
