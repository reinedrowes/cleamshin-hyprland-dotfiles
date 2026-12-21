-- Cleamshin appearance / look and feel
-- https://wiki.hypr.land/configuring/core/config-options/

local home = os.getenv("HOME") or ""
local cfg = (os.getenv("XDG_CONFIG_HOME") or (home .. "/.config")) .. "/cleamshin"

local layout = "dwindle"
local layout_file = io.open(cfg .. "/layout_mode", "r")
if layout_file then
    local value = layout_file:read("*l")
    layout_file:close()
    if value == "master" then
        layout = "master"
    end
end

hl.config({
    general = {
        gaps_in = 5,
        gaps_out = 12,
        border_size = 2,
        resize_on_border = true,
        allow_tearing = false,
        layout = layout,
    },

    decoration = {
        rounding = 25,
        rounding_power = 2.4,

        active_opacity = 0.97,
        inactive_opacity = 0.9,
        fullscreen_opacity = 1.0,

        blur = {
            enabled = true,
            size = 4,
            passes = 2,
            new_optimizations = true,
            vibrancy = 0.1,
            noise = 0.02,
            contrast = 1.0,
            brightness = 1.0,
            popups = false,
        },

        shadow = {
            enabled = true,
            range = 20,
            render_power = 3,
        },
    },

    dwindle = {
        preserve_split = true,
    },

    master = {
        new_status = "master",
    },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        animate_manual_resizes = false,
        focus_on_activate = true,
    },

    input = {
        kb_layout = "us",
        follow_mouse = 1,
        sensitivity = 0,
        touchpad = {
            natural_scroll = true,
        },
    },
})

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
