#!/usr/bin/env bash
# Copies a device picture into <dir>, removing a uniform background when a
# tool is available. Prints the resulting path.
# Usage: device-image.sh <source> <destination-dir>
set -u

src="${1:-}"
dir="${2:-}"
[ -f "$src" ] && [ -n "$dir" ] || exit 1
mkdir -p "$dir"

# rembg (AI background removal) gives the best result when installed.
if command -v rembg >/dev/null 2>&1; then
    if rembg i "$src" "$dir/images.png" >/dev/null 2>&1; then
        printf '%s\n' "$dir/images.png"
        exit 0
    fi
fi

# ImageMagick: make the corner color transparent.
if command -v magick >/dev/null 2>&1 || command -v convert >/dev/null 2>&1; then
    im=convert
    command -v magick >/dev/null 2>&1 && im=magick
    corner=$("$im" "$src" -format '%[pixel:p{0,0}]' info: 2>/dev/null)
    if [ -n "$corner" ] && "$im" "$src" -fuzz 12% -transparent "$corner" "$dir/images.png" 2>/dev/null; then
        printf '%s\n' "$dir/images.png"
        exit 0
    fi
fi

# ffmpeg: chroma-key the corner color.
if command -v ffmpeg >/dev/null 2>&1; then
    rgb=$(ffmpeg -v error -i "$src" -frames:v 1 \
        -vf 'crop=16:16:0:0,scale=1:1' -f rawvideo -pix_fmt rgb24 - 2>/dev/null | od -An -tu1)
    read -r r g b <<< "$rgb"
    if [ -n "${r:-}" ] && [ -n "${g:-}" ] && [ -n "${b:-}" ]; then
        hex=$(printf '%02x%02x%02x' "$r" "$g" "$b")
        if ffmpeg -v error -y -i "$src" \
            -vf "colorkey=0x$hex:0.12:0.05,format=rgba" "$dir/images.png" 2>/dev/null; then
            printf '%s\n' "$dir/images.png"
            exit 0
        fi
    fi
fi

# Last resort: copy the image unchanged.
ext="${src##*.}"
cp -f "$src" "$dir/images.$ext"
printf '%s\n' "$dir/images.$ext"
