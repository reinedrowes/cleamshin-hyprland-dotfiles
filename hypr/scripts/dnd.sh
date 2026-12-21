#!/usr/bin/env bash
# Do-Not-Disturb via mako modes.
command -v makoctl >/dev/null 2>&1 || exit 0

case "${1:-status}" in
    status)
        makoctl mode 2>/dev/null | grep -qx 'do-not-disturb' && echo 1 || echo 0
        ;;
    toggle)
        if makoctl mode 2>/dev/null | grep -qx 'do-not-disturb'; then
            makoctl mode -r do-not-disturb
        else
            makoctl mode -a do-not-disturb
        fi
        ;;
    *)
        echo "usage: $0 {status|toggle}" >&2
        exit 1
        ;;
esac
