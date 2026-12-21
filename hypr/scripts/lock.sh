#!/usr/bin/env bash
# Locks the session with whichever locker is installed.
if command -v hyprlock >/dev/null 2>&1; then
    exec hyprlock
elif command -v swaylock >/dev/null 2>&1; then
    exec swaylock -f -c 1a1f2b
elif command -v loginctl >/dev/null 2>&1; then
    exec loginctl lock-session
fi
