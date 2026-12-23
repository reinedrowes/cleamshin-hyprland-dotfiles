#!/usr/bin/env bash
# Choose the picture shown in the Devices tab.
BASE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../.." && pwd)"

mapfile -t images < <(find "$HOME/Pictures" "$HOME/Downloads" "$BASE/wallpapers" "$BASE/device" \
    -maxdepth 2 -type f \
    \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) \
    2>/dev/null | sort -u)

[ "${#images[@]}" -gt 0 ] || exit 0

names=()
for f in "${images[@]}"; do
    names+=("$(basename "$f")")
done

choice=$(
    for i in "${!names[@]}"; do
        printf '%s\0icon\x1f%s\n' "${names[$i]}" "${images[$i]}"
    done | rofi -dmenu -i -show-icons \
        -config "$BASE/rofi/config.rasi" \
        -theme "$BASE/rofi/themes/wallpaper.rasi" \
        -p "Device picture"
)

[ -n "$choice" ] || exit 0

for i in "${!names[@]}"; do
    if [ "${names[$i]}" = "$choice" ]; then
        mkdir -p "$BASE/device"
        # Keep the previous image as a backup (ignored by the devices tab).
        for old in "$BASE/device"/images.* "$BASE/device"/device.*; do
            [ -f "$old" ] && mv -f "$old" "$BASE/device/previous-image.bak"
        done
        "$BASE/hypr/scripts/device-image.sh" "${images[$i]}" "$BASE/device" >/dev/null
        break
    fi
done
