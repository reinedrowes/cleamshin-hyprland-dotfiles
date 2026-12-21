#!/usr/bin/env bash
# Emoji picker: rofi list, copies the chosen emoji.
BASE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../.." && pwd)"

pairs=(
    "1F600 grin" "1F602 joy" "1F60D heart eyes" "1F914 thinking" "1F44D thumbs up"
    "1F44E thumbs down" "1F64F pray" "1F4AA flex" "1F525 fire" "2728 sparkles"
    "2764 heart" "1F494 broken heart" "1F389 party" "1F680 rocket" "1F4A1 idea"
    "2705 check" "274C cross" "26A0 warning" "1F512 lock" "1F513 unlock"
    "1F4BB laptop" "1F427 linux" "1F4C1 folder" "1F4C4 file" "1F5BC image"
    "1F3B5 music" "25B6 play" "23F8 pause" "1F4F7 camera" "1F50D search"
    "1F4DE phone" "2709 mail" "1F4AC speech" "1F47E game" "1F3AE controller"
    "2615 coffee" "1F37A beer" "1F355 pizza" "1F352 cherry" "1F335 cactus"
    "1F319 moon" "2600 sun" "1F327 rain" "2744 snow" "1F30A wave"
)

lines=()
for p in "${pairs[@]}"; do
    code="${p%% *}"
    label="${p#* }"
    printf -v glyph "\\U%08x" "$((16#$code))"
    lines+=("$glyph  $label")
done

choice=$(printf '%s\n' "${lines[@]}" | rofi -dmenu -i \
    -config "$BASE/rofi/config.rasi" \
    -theme "$BASE/rofi/themes/menu.rasi" \
    -p "Emoji")

[ -n "$choice" ] || exit 0

glyph="${choice%%  *}"
printf '%s' "$glyph" | wl-copy 2>/dev/null || true
