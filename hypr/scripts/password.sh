#!/usr/bin/env bash
# Generates a random password and copies it.
len="${1:-24}"

if command -v openssl >/dev/null 2>&1; then
    pass=$(openssl rand -base64 64 | tr -dc 'A-Za-z0-9!@#$%^&*()-_=+' | head -c "$len")
else
    pass=$(tr -dc 'A-Za-z0-9!@#$%^&*()-_=+' < /dev/urandom | head -c "$len")
fi

[ -n "$pass" ] || exit 1
printf '%s' "$pass" | wl-copy 2>/dev/null || true
notify-send -a Cleamshin "Password" "Generated ${len} characters - copied to clipboard" 2>/dev/null || true
