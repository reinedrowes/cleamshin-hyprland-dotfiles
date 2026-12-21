#!/usr/bin/env bash
# Cycle through the Cleamshin themes: aurora -> frost -> blossom -> dusk -> ember
set -e

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CONF="$ROOT/hypr/hyprland.conf"
THEME_FILE_DIR="$ROOT/hypr/themes"
ROFI_CONF="$ROOT/rofi/config"
CURRENT_THEME_FILE="$ROOT/current_theme"

THEMES=(aurora frost blossom dusk ember)

get_current() {
    if [ -f "$CURRENT_THEME_FILE" ]; then
        cat "$CURRENT_THEME_FILE"
    else
        grep -oP 'source = \K\S+' "$CONF" | xargs basename | sed 's/\.conf$//'
    fi
}

rgb_to_hex() {
    local rgb="$1"
    if [[ "$rgb" =~ rgb\(([0-9]+),\ *([0-9]+),\ *([0-9]+)\) ]]; then
        echo "#$(printf '%02x%02x%02x' "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}")"
    else
        echo "#000000"
    fi
}

get_var() {
    local file="$1" var="$2"
    sed -n "s/^[$]${var} *= *//p" "$file" | head -1
}

generate_rofi_config() {
    local theme="$1"
    local tfile="$THEME_FILE_DIR/$theme.conf"
    {
        echo "*background $(rgb_to_hex "$(get_var "$tfile" bg)")"
        echo "*foreground $(rgb_to_hex "$(get_var "$tfile" fg)")"
        echo "*accent $(rgb_to_hex "$(get_var "$tfile" accent)")"
        echo "*activewindowbackground $(rgb_to_hex "$(get_var "$tfile" accent)")"
        echo "*urgentwindowforeground $(rgb_to_hex "$(get_var "$tfile" danger)")"
    } > "$ROFI_CONF"
}

current="$(get_current)"
next=""
idx=-1
for i in "${!THEMES[@]}"; do
    if [ "${THEMES[$i]}" = "$current" ]; then idx=$i; break; fi
done
if [ "$idx" -ge 0 ]; then
    next="${THEMES[$(( (idx + 1) % ${#THEMES[@]} ))]}"
fi
if [ -z "$next" ]; then
    echo "Already on last theme: $current"
    exit 0
fi

sed -i "s|^source = .*/hypr/themes/[a-z]*\.conf|source = $ROOT/hypr/themes/$next.conf|" "$CONF"
echo "$next" > "$CURRENT_THEME_FILE"
generate_rofi_config "$next"

if command -v hyprctl >/dev/null 2>&1 && hyprctl socket >/dev/null 2>&1; then
    hyprctl reload
fi

echo "Theme switched to $next"
