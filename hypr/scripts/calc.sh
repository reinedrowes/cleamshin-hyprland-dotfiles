#!/usr/bin/env bash
# Rofi calculator - evaluates the expression and copies the result.
BASE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../.." && pwd)"

expr=$(rofi -dmenu -lines 0 \
    -config "$BASE/rofi/config.rasi" \
    -theme "$BASE/rofi/themes/menu.rasi" \
    -p "=")

[ -n "$expr" ] || exit 0

result=$(python3 -c 'import math, sys
try:
    print(eval(sys.argv[1], {"__builtins__": {}}, {"math": math}))
except Exception:
    sys.exit(1)' "$expr" 2>/dev/null) || {
    notify-send -a Cleamshin "Calculator" "Invalid expression" 2>/dev/null
    exit 1
}

printf '%s' "$result" | wl-copy 2>/dev/null || true
notify-send -a Cleamshin "Calculator" "$expr = $result" 2>/dev/null || true
