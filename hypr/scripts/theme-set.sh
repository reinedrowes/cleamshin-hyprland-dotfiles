#!/usr/bin/env bash
# Switches the Cleamshin theme everywhere:
#   Hyprland borders, wallpaper, rofi colors, kitty colors (matugen),
#   mako notifications, island palette (live).
# Usage: theme-set.sh <theme> [--no-reload] [--no-wallpaper]
set -uo pipefail

BASE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../.." && pwd)"
name="${1:-}"
CONF="$BASE/hypr/themes/$name.lua"

available=$(cd "$BASE/hypr/themes" 2>/dev/null && ls *.lua 2>/dev/null | sed 's/\.lua$//' | paste -sd'|')
if [ -z "$name" ] || [ ! -f "$CONF" ]; then
    echo "usage: $0 <${available:-aurora}> [--no-reload] [--no-wallpaper]" >&2
    exit 1
fi
shift || true

no_reload=0
no_wallpaper=0
for arg in "$@"; do
    case "$arg" in
        --no-reload) no_reload=1 ;;
        --no-wallpaper) no_wallpaper=1 ;;
    esac
done

printf '%s\n' "$name" > "$BASE/current_theme"
# Theme switches reset a manually picked wallpaper.
rm -f "$BASE/current_wallpaper"

get() {
    sed -n "s/^[[:space:]]*$1[[:space:]]*=[[:space:]]*\"\([^\"]*\)\".*/\1/p" "$CONF" | head -1
}

bg=$(get bg)
bgalt=$(get bgAlt)
fg=$(get fg)
muted=$(get muted)
accent=$(get accent)
accent2=$(get accent2)
onaccent=$(get accentText)
danger=$(get danger)
label=$(get name)
wall_name=$(get wallpaper)

mkdir -p "$BASE/rofi/themes"
cat > "$BASE/rofi/themes/colors.rasi" <<EOF
* {
    bg: ${bg:-#1a1f2b};
    bgAlt: ${bgalt:-#232833};
    fg: ${fg:-#e6edf7};
    muted: ${muted:-#9aa5b5};
    accent: ${accent:-#7aa2f7};
    accent2: ${accent2:-#89dceb};
    accentText: ${onaccent:-#10141d};
    danger: ${danger:-#f7768e};
    outline: ${muted:-#9aa5b5};
}
EOF

# ---- kitty colors (from the wallpaper via matugen, with a theme fallback) ----
kitty_dir="${XDG_CONFIG_HOME:-$HOME/.config}/kitty"
if [ -d "$kitty_dir" ]; then
    wall="$wall_name"
    [ -n "$wall" ] || wall="$name.jpg"
    case "$wall" in
        /*) ;;
        *) wall="$BASE/wallpapers/$wall" ;;
    esac

    mode="dark"
    [ "$name" = "frost" ] && mode="light"
    prefer="darkness"
    [ "$mode" = "light" ] && prefer="lightness"

    cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/cleamshin"
    cache_json="$cache_dir/matugen-${name}-${mode}.json"
    mkdir -p "$cache_dir"
    if [ ! -s "$cache_json" ] || [ "$wall" -nt "$cache_json" ] || [ "$CONF" -nt "$cache_json" ]; then
        if command -v matugen >/dev/null 2>&1 && [ -f "$wall" ]; then
            matugen image "$wall" --prefer "$prefer" -m "$mode" -j hex --dry-run 2>/dev/null > "$cache_json.tmp" \
                && mv "$cache_json.tmp" "$cache_json" || rm -f "$cache_json.tmp"
        fi
    fi

    generated=0
    if command -v python3 >/dev/null 2>&1 && [ -s "$cache_json" ]; then
        python3 - "$cache_json" "$kitty_dir/cleamshin.conf" "$name" "$mode" "$accent" "$accent2" "$onaccent" <<'PYEOF'
import json
import sys

src, dst, name, mode = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
theme_accent, theme_accent2, theme_on_accent = sys.argv[5], sys.argv[6], sys.argv[7]
data = json.load(open(src))
base = {k.lower(): v for k, v in data.get("base16", {}).items()}
colors = data.get("colors", {})


def pick(entry):
    return entry.get(mode, entry.get("default", {"color": "#000000"}))["color"]


def opposite(entry):
    other = "light" if mode == "dark" else "dark"
    return entry.get(other, entry.get("default", {"color": "#000000"}))["color"]


def role(key, fallback):
    entry = colors.get(key)
    return pick(entry) if entry else fallback


base00 = pick(base["base00"])
base05 = pick(base["base05"])
bg = role("background", base00)
fg = role("on_background", base05)
accent = theme_accent or role("primary", pick(base["base0d"]))
on_accent = theme_on_accent or role("on_primary", bg)
outline = role("outline", fg)

ansi = {
    0: base00,
    1: pick(base["base08"]),
    2: pick(base["base0b"]),
    3: pick(base["base0a"]),
    4: pick(base["base0d"]),
    5: pick(base["base0e"]),
    6: pick(base["base0c"]),
    7: base05,
    8: pick(base["base03"]),
    9: opposite(base["base08"]),
    10: opposite(base["base0b"]),
    11: opposite(base["base0a"]),
    12: opposite(base["base0d"]),
    13: opposite(base["base0e"]),
    14: opposite(base["base0c"]),
    15: opposite(base["base05"]),
}

def ensure_v(hexstr, min_v, max_v=1.0):
    import colorsys
    r, g, b = int(hexstr[1:3], 16), int(hexstr[3:5], 16), int(hexstr[5:7], 16)
    h, sat, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    v = max(min_v, min(v, max_v))
    if min_v >= 0.5:
        sat = max(sat, 0.35)
    rr, gg, bb = colorsys.hsv_to_rgb(h, sat, v)
    return "#%02x%02x%02x" % (int(rr * 255), int(gg * 255), int(bb * 255))


# Matugen's base16 ramp is tonal, not a terminal palette: keep the hues
# but guarantee readable luminance.
for i in range(1, 7):
    ansi[i] = ensure_v(ansi[i], 0.60)
    ansi[8 + i] = ensure_v(ansi[8 + i], 0.80)
ansi[0] = ensure_v(ansi[0], 0.0, 0.18)
ansi[8] = ensure_v(ansi[8], 0.0, 0.32)
ansi[7] = ensure_v(ansi[7], 0.75)
ansi[15] = ensure_v(ansi[15], 0.92)

lines = [
    f"# Generated by Cleamshin via matugen (theme: {name}) - do not edit.",
    f"foreground            {fg}",
    f"background            {bg}",
    f"cursor                {accent}",
    f"cursor_text_color     {on_accent}",
    f"selection_foreground  {on_accent}",
    f"selection_background  {accent}",
    f"url_color             {theme_accent2 or role('tertiary', accent)}",
    f"active_border_color   {accent}",
    f"inactive_border_color {outline}",
    "",
]
lines += [f"color{i:<2} {ansi[i]}" for i in range(16)]
open(dst, "w").write("\n".join(lines) + "\n")
PYEOF
        [ -s "$kitty_dir/cleamshin.conf" ] && generated=1
    fi

    if [ "$generated" -eq 0 ]; then
        case "$name" in
            aurora)  ansi="#1b2436 #f7768e #9ece6a #e0af68 #7aa2f7 #bb9af7 #7dcfff #c0caf5 #4b5b76 #ff92a9 #b4e380 #f0c987 #9ab8ff #d3b8ff #a3e1ff #e6edf7" ;;
            blossom) ansi="#2d252d #f38ba8 #a6e3a1 #f9e2af #cba6f7 #f2a7c2 #89dceb #f5eaf2 #6e5c6a #ffa8c0 #c5f2c0 #ffeec9 #e0c6ff #ffc4d8 #b0eff7 #ffffff" ;;
            dusk)    ansi="#241a33 #f7768e #9ece6a #e0af68 #b48ef7 #d386f0 #7dcfff #e6e1f5 #5d4a75 #ff9bb0 #bce88f #f4cc8f #cfb2ff #e9aaff #a8e4ff #ffffff" ;;
            frost)   ansi="#d8e9f8 #d9536f #2e8b57 #b58900 #035dce #8250df #0e7c86 #0b2540 #9db4c9 #e8768e #4fa974 #d0a520 #2b7fff #a475f0 #29a3ad #1f2a3a" ;;
            horizon) ansi="#1a2440 #f07167 #8fd18a #f2c46d #838ad1 #b48ee0 #7fd0e0 #e7ebff #56618c #ff948c #b3e6af #ffdd96 #a5abf0 #d3b2ff #abe8f2 #ffffff" ;;
            *)       ansi="#2d2d2d #cc6666 #b5bd68 #f0c674 #81a2be #b294bb #8abeb7 #c5c8c6 #666666 #d54e53 #b9ca4a #e7c547 #7aa6da #c397d8 #70c0b1 #eaeaea" ;;
        esac
        read -r a0 a1 a2 a3 a4 a5 a6 a7 a8 a9 a10 a11 a12 a13 a14 a15 <<< "$ansi"
        cat > "$kitty_dir/cleamshin.conf" <<EOF
# Generated by Cleamshin (theme: $name) - do not edit.
foreground            ${fg:-#e6edf7}
background            ${bg:-#1a1f2b}
cursor                ${accent:-#7aa2f7}
cursor_text_color     ${onaccent:-#10141d}
selection_foreground  ${onaccent:-#10141d}
selection_background  ${accent:-#7aa2f7}
url_color             ${accent2:-#89dceb}
active_border_color   ${accent:-#7aa2f7}
inactive_border_color ${muted:-#9aa5b5}

color0  $a0
color1  $a1
color2  $a2
color3  $a3
color4  $a4
color5  $a5
color6  $a6
color7  $a7
color8  $a8
color9  $a9
color10 $a10
color11 $a11
color12 $a12
color13 $a13
color14 $a14
color15 $a15
EOF
    fi

    pkill -USR1 -x kitty 2>/dev/null || true
fi

# ---- waybar colors (from the wallpaper via matugen) ----
waybar_dir="${XDG_CONFIG_HOME:-$HOME/.config}/waybar"
if [ -d "$waybar_dir" ]; then
    wb_wall="$wall_name"
    [ -n "$wb_wall" ] || wb_wall="$name.jpg"
    case "$wb_wall" in
        /*) ;;
        *) wb_wall="$BASE/wallpapers/$wb_wall" ;;
    esac

    wb_mode="dark"
    [ "$name" = "frost" ] && wb_mode="light"
    wb_prefer="darkness"
    [ "$wb_mode" = "light" ] && wb_prefer="lightness"

    wb_cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/cleamshin"
    wb_cache="$wb_cache_dir/matugen-${name}-${wb_mode}.json"
    mkdir -p "$wb_cache_dir"
    if [ ! -s "$wb_cache" ] || [ "$wb_wall" -nt "$wb_cache" ] || [ "$CONF" -nt "$wb_cache" ]; then
        if command -v matugen >/dev/null 2>&1 && [ -f "$wb_wall" ]; then
            matugen image "$wb_wall" --prefer "$wb_prefer" -m "$wb_mode" -j hex --dry-run 2>/dev/null > "$wb_cache.tmp" \
                && mv "$wb_cache.tmp" "$wb_cache" || rm -f "$wb_cache.tmp"
        fi
    fi

    if command -v python3 >/dev/null 2>&1 && [ -s "$wb_cache" ]; then
        python3 - "$wb_cache" "$waybar_dir/colors.css" "$wb_mode" "$accent" "$accent2" <<'PYEOF'
import json
import sys

data = json.load(open(sys.argv[1]))
colors = data.get("colors", {})
mode = sys.argv[3]
theme_accent = sys.argv[4]
theme_accent2 = sys.argv[5]


def pick(name, fallback):
    entry = colors.get(name)
    if entry and mode in entry:
        return entry[mode]["color"]
    if entry and "default" in entry:
        return entry["default"]["color"]
    return fallback


values = {
    "bg": pick("background", "#111318"),
    "bgAlt": pick("surface_container", "#1a1c22"),
    "fg": pick("on_background", "#e3e4ea"),
    "muted": pick("outline", "#8d9199"),
    "accent": theme_accent or pick("primary", "#a1cafd"),
    "accent2": theme_accent2 or pick("tertiary", "#d7bee4"),
    "danger": pick("error", "#ffb4ab"),
}

with open(sys.argv[2], "w") as f:
    f.write("/* Generated by Cleamshin via matugen - do not edit. */\n")
    for key, value in values.items():
        f.write(f"@define-color {key} {value};\n")
PYEOF
    else
        cat > "$waybar_dir/colors.css" <<EOF
/* Generated by Cleamshin (theme: $name) - do not edit. */
@define-color bg ${bg:-#1a1f2b};
@define-color bgAlt ${bgalt:-#232833};
@define-color fg ${fg:-#e6edf7};
@define-color muted ${muted:-#9aa5b5};
@define-color accent ${accent:-#7aa2f7};
@define-color accent2 ${accent2:-#89dceb};
@define-color danger ${danger:-#f7768e};
EOF
    fi

    # Reload a running Waybar so the new palette applies immediately.
    if pgrep -x waybar >/dev/null; then
        pkill -x waybar
        sleep 0.2
        setsid waybar -c "$waybar_dir/config.jsonc" -s "$waybar_dir/style.css" >/dev/null 2>&1 &
    fi
fi

# ---- hyprlock colors ----
hl_dir="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
if [ -d "$hl_dir" ]; then
    to_rgba() {
        local h=${1#\#}
        printf 'rgba(%d, %d, %d, %s)' "0x${h:0:2}" "0x${h:2:2}" "0x${h:4:2}" "$2"
    }
    {
        echo "# Generated by Cleamshin (theme: $name) - do not edit."
        echo "\$accent = $(to_rgba "${accent:-#7aa2f7}" 0.95)"
        echo "\$accent2 = $(to_rgba "${accent2:-#89dceb}" 0.95)"
        echo "\$text = $(to_rgba "${fg:-#e6edf7}" 0.96)"
        echo "\$muted = $(to_rgba "${muted:-#9aa5b5}" 0.90)"
        echo "\$surface = $(to_rgba "${bgalt:-#232833}" 0.85)"
        echo "\$danger = $(to_rgba "${danger:-#f7768e}" 0.95)"
        echo "\$warn = rgba(246, 168, 110, 0.95)"
    } > "$hl_dir/hyprlock-colors.conf"
fi

# ---- mako notifications ----
mako_dir="${XDG_CONFIG_HOME:-$HOME/.config}/mako"
if [ -d "$mako_dir" ]; then
    cat > "$mako_dir/config" <<EOF
# Generated by Cleamshin (theme: $name) - do not edit.
font=JetBrains Mono 10
background-color=${bg:-#1a1f2b}ee
text-color=${fg:-#e6edf7}
border-color=${accent:-#7aa2f7}
border-size=1
border-radius=16
progress-color=over ${accent:-#7aa2f7}

icons=1
max-icon-size=32
icon-border-radius=8
default-timeout=5000
max-visible=4

width=340
margin=8
padding=12
anchor=top-right
layer=overlay

group-by=app-name

[urgency=high]
border-color=${danger:-#f7768e}
default-timeout=0

[mode=do-not-disturb]
invisible=1
EOF
    command -v makoctl >/dev/null 2>&1 && makoctl reload >/dev/null 2>&1 || true
fi

# ---- wlogout ----
wlogout_dir="${XDG_CONFIG_HOME:-$HOME/.config}/wlogout"
if [ -d "$wlogout_dir" ]; then
    to_rgb() {
        local h=${1#\#}
        printf '%d, %d, %d' "0x${h:0:2}" "0x${h:2:2}" "0x${h:4:2}"
    }
    bg_rgb=$(to_rgb "${bg:-#1a1f2b}")
    alt_rgb=$(to_rgb "${bgalt:-#232833}")
    fg_rgb=$(to_rgb "${fg:-#e6edf7}")
    acc_rgb=$(to_rgb "${accent:-#7aa2f7}")

    cat > "$wlogout_dir/style.css" <<EOF
/* Generated by Cleamshin (theme: $name) - do not edit. */
* {
    background-image: none;
    box-shadow: none;
    font-family: "JetBrains Mono";
    font-size: 12px;
}

window {
    background-color: rgba($bg_rgb, 0.55);
}

button {
    color: ${fg:-#e6edf7};
    background-color: rgba($alt_rgb, 0.88);
    border-radius: 20px;
    border-style: solid;
    border-width: 1px;
    border-color: rgba($fg_rgb, 0.12);
    margin: 8px;
    background-repeat: no-repeat;
    background-position: center;
    background-size: 22%;
}

button:hover, button:focus, button:active {
    background-color: rgba($acc_rgb, 0.42);
    border-color: ${accent:-#7aa2f7};
    outline-style: none;
}

#lock     { background-image: image(url("/usr/share/wlogout/icons/lock.png")); }
#logout   { background-image: image(url("/usr/share/wlogout/icons/logout.png")); }
#suspend  { background-image: image(url("/usr/share/wlogout/icons/suspend.png")); }
#reboot   { background-image: image(url("/usr/share/wlogout/icons/reboot.png")); }
#shutdown { background-image: image(url("/usr/share/wlogout/icons/shutdown.png")); }
EOF
fi

if [ "$no_wallpaper" -eq 0 ]; then
    "$BASE/hypr/scripts/wallpaper.sh" || true
fi

if [ "$no_reload" -eq 0 ] && command -v hyprctl >/dev/null 2>&1 && [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    # Update only the border colors - a full reload can hitch the compositor.
    acc_hex=${accent#\#}
    mut_hex=${muted#\#}
    hyprctl eval "hl.config({ general = { col = { active_border = \"rgba(${acc_hex:-7aa2f7}ee)\", inactive_border = \"rgba(${mut_hex:-9aa5b5}44)\" } } })" >/dev/null 2>&1 \
        || hyprctl reload >/dev/null 2>&1 || true
fi

if command -v notify-send >/dev/null 2>&1; then
    # Mako shows this briefly (3s) with the new theme colors.
    notify-send -a Cleamshin -t 3000 -i preferences-desktop-theme \
        "Theme: ${label:-$name}" "${label:-$name} applied" 2>/dev/null || true
fi
