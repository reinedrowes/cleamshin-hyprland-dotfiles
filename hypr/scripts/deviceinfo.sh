#!/usr/bin/env bash
# Prints hardware identity for the Cleamshin Devices tab.
export LC_ALL=C

BASE="$(cd "$(dirname "$(readlink -f "$0")")/../.." && pwd)"

dmi() { cat "/sys/class/dmi/id/$1" 2>/dev/null | tr -d '\n'; }

device_image=$(find "$BASE/device" -maxdepth 1 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) 2>/dev/null | head -1)

vendor=$(dmi sys_vendor)
product=$(dmi product_name)
version=$(dmi product_version)
board=$(dmi board_name)
board_vendor=$(dmi board_vendor)
bios_vendor=$(dmi bios_vendor)
bios_version=$(dmi bios_version)
bios_date=$(dmi bios_date)

chassis_raw=$(dmi chassis_type)
case "$chassis_raw" in
    8|9|10|14) chassis="Laptop" ;;
    3|4|6|7)   chassis="Desktop" ;;
    30)        chassis="Tablet" ;;
    *)         chassis="" ;;
esac

host=$(cat /etc/hostname 2>/dev/null || hostname)

distro="Linux"
distro_id="linux"
if [ -r /etc/os-release ]; then
    distro=$(sh -c '. /etc/os-release; printf "%s" "${PRETTY_NAME:-${NAME:-Linux}}"')
    distro_id=$(sh -c '. /etc/os-release; printf "%s" "${ID:-linux}"')
fi
data_dir="${XDG_DATA_HOME:-$HOME/.local/share}/cleamshin"
distro_logo=""
# install.sh pins the detected distro logo under the data dir so the git
# checkout stays clean; fall back to the bundled asset.
for f in "$data_dir"/distro-logo.* "$BASE"/assets/distro-logo.*; do
    [ -f "$f" ] && distro_logo="$f" && break
done

# Generic across Arch-based (and other) distros.
if [ -z "$distro_logo" ]; then
for d in /usr/share/icons /usr/share/pixmaps "$HOME/.local/share/icons"; do
    for name in "$distro_id" archlinux arch linux tux; do
        for ext in svg png; do
            if [ -f "$d/$name.$ext" ]; then
                distro_logo="$d/$name.$ext"
                break 3
            fi
        done
    done
done
fi
if [ -z "$distro_logo" ]; then
    distro_logo=$(find /usr/share/icons/hicolor -maxdepth 3 -type f \
        \( -iname "*distributor-logo*" -o -iname "*$distro_id*" \) 2>/dev/null | head -1)
fi
kernel=$(uname -r)
cpu=$(awk -F': ' '/model name/{print $2; exit}' /proc/cpuinfo)
cores=$(nproc 2>/dev/null || echo 1)
memory=$(awk '/^MemTotal:/{printf "%.0f", $2/1048576}' /proc/meminfo)

gpu=""
if command -v lspci >/dev/null 2>&1; then
    gpu=$(lspci 2>/dev/null | awk -F': ' '/VGA compatible controller|3D controller/{print $2; exit}')
fi
if [ -z "$gpu" ]; then
    gpu=$(cat /sys/class/drm/card*/device/uevent 2>/dev/null | awk -F= '/^DRIVER=/{print $2; exit}')
fi

cat <<EOF
vendor=$vendor
product=$product
version=$version
board=$board
boardVendor=$board_vendor
biosVendor=$bios_vendor
biosVersion=$bios_version
biosDate=$bios_date
chassis=$chassis
host=$host
kernel=$kernel
cpu=$cpu
cores=$cores
memory=$memory
gpu=$gpu
deviceImage=$device_image
distro=$distro
distroId=$distro_id
distroLogo=$distro_logo
EOF
