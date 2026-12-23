#!/usr/bin/env bash
# Cycles through the Cleamshin themes.
# Lua config (Hyprland 0.55+): delegates to theme-set.sh.
# Legacy .conf config: updates hypr/legacy-conf/hyprland.conf.
set -u

ROOT="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../.." && pwd)"
CURRENT_THEME_FILE="$ROOT/current_theme"

current=$(tr -d '[:space:]' < "$CURRENT_THEME_FILE" 2>/dev/null)
current=${current:-aurora}

next_theme() { # next_theme <dir> <ext> <current>
    local dir="$1" ext="$2" cur="$3"
    local -a names=()
    local f

    for f in "$dir"/*."$ext"; do
        [ -f "$f" ] || continue
        names+=("$(basename "$f" ".$ext")")
    done
    [ "${#names[@]}" -gt 0 ] || return 1

    local i found=-1
    for i in "${!names[@]}"; do
        if [ "${names[$i]}" = "$cur" ]; then
            found=$i
            break
        fi
    done

    if [ "$found" -ge 0 ]; then
        printf '%s\n' "${names[$(((found + 1) % ${#names[@]}))]}"
    else
        printf '%s\n' "${names[0]}"
    fi
}

if [ -f "$ROOT/hypr/hyprland.lua" ]; then
    next=$(next_theme "$ROOT/hypr/themes" lua "$current") || exit 0
    exec "$ROOT/hypr/scripts/theme-set.sh" "$next"
fi

# Legacy .conf setup
CONF="$ROOT/hypr/legacy-conf/hyprland.conf"
[ -f "$CONF" ] || { echo "no Hyprland config found" >&2; exit 1; }

next=$(next_theme "$ROOT/hypr/legacy-conf/themes" conf "$current") || exit 0
sed -i "s|^source = .*/themes/.*\.conf|source = ~/.config/cleamshin/hypr/legacy-conf/themes/$next.conf|" "$CONF"
printf '%s\n' "$next" > "$CURRENT_THEME_FILE"

if command -v hyprctl >/dev/null 2>&1 && hyprctl version >/dev/null 2>&1; then
    hyprctl reload >/dev/null 2>&1 || true
fi

echo "Theme switched to $next"
