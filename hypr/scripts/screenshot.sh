#!/usr/bin/env bash
# Screenshots: region (copy), full (copy), save (region to file).
set -u

mode="${1:-region}"
DIR="${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"

have() { command -v "$1" >/dev/null 2>&1; }
notify() { notify-send -a Cleamshin "Screenshot" "$1" 2>/dev/null || true; }

have grim || { notify "grim is not installed"; exit 1; }

mkdir -p "$DIR"
stamp=$(date +%F_%H-%M-%S)

copy_or_save() {
    if have wl-copy; then
        wl-copy
        notify "Copied to clipboard"
    else
        cat > "$DIR/screenshot-$stamp.png"
        notify "Saved to $DIR"
    fi
}

case "$mode" in
    region)
        have slurp || { notify "slurp is not installed"; exit 1; }
        geom=$(slurp) || exit 0
        grim -g "$geom" - | copy_or_save
        ;;
    full)
        grim - | copy_or_save
        ;;
    save)
        have slurp || { notify "slurp is not installed"; exit 1; }
        geom=$(slurp) || exit 0
        grim -g "$geom" "$DIR/screenshot-$stamp.png"
        notify "Saved to $DIR"
        ;;
    *)
        echo "usage: $0 {region|full|save}" >&2
        exit 1
        ;;
esac
