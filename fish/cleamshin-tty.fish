# Start Hyprland when logging in on tty1 (installed by cleamshin install.sh --tty-autostart).
if status is-login; and test -z "$WAYLAND_DISPLAY"; and test -z "$SSH_TTY"; and string match -q "/dev/tty1" (tty)
    if command -q start-hyprland
        exec start-hyprland
    else
        exec Hyprland
    end
end
