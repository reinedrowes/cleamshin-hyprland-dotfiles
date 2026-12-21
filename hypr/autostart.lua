-- Cleamshin autostart
-- https://wiki.hypr.land/configuring/core/autostart/

local home = os.getenv("HOME") or ""
local cfg = (os.getenv("XDG_CONFIG_HOME") or (home .. "/.config")) .. "/cleamshin"

hl.on("hyprland.start", function()
    hl.exec_cmd(cfg .. "/hypr/scripts/autostart.sh")
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("gnome-keyring-daemon --start --components=secrets")
end)
