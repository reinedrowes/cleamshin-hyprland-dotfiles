-- Cleamshin animations
-- Adopted from the user animations.lua: fluid, springy Fluent motion.

hl.config({ animations = { enabled = true } })

-- Window animation style: slide (default) or popin. Set from Settings ->
-- Appearance or with hypr/scripts/animation-style.sh.
local home = os.getenv("HOME") or ""
local cfg = (os.getenv("XDG_CONFIG_HOME") or (home .. "/.config")) .. "/cleamshin"
local window_style = "slide"
local style_file = io.open(cfg .. "/animation_style", "r")
if style_file then
    local value = style_file:read("*l")
    style_file:close()
    if value and value:match("popin") then
        window_style = "popin 87%"
    end
end

hl.curve("wind",         { type = "bezier", points = { {0.05, 0.9}, {0.1, 1.05} } })
hl.curve("winIn",        { type = "bezier", points = { {0.1, 1.1},  {0.1, 1.1}  } })
hl.curve("winOut",       { type = "bezier", points = { {0.3, -0.3}, {0, 1}      } })
hl.curve("liner",        { type = "bezier", points = { {1, 1},      {1, 1}      } })
hl.curve("almostLinear", { type = "bezier", points = { {0.5, 0.5},  {0.75, 1.0} } })

hl.animation({ leaf = "windows",     enabled = true, speed = 6,    bezier = "wind",   style = window_style })
hl.animation({ leaf = "windowsIn",   enabled = true, speed = 6,    bezier = "winIn",  style = window_style })
hl.animation({ leaf = "windowsOut",  enabled = true, speed = 5,    bezier = "winOut", style = window_style })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 5,    bezier = "wind",   style = "slide" })
hl.animation({ leaf = "border",      enabled = true, speed = 1,    bezier = "liner" })
-- borderangle loop disabled: it repaints forever and heats the GPU
hl.animation({ leaf = "borderangle", enabled = false })
hl.animation({ leaf = "layers",      enabled = true, speed = 6,    bezier = "wind",   style = "popin 90%" })
hl.animation({ leaf = "workspaces",  enabled = true, speed = 5,    bezier = "wind" })
hl.animation({ leaf = "fadeIn",      enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",     enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",        enabled = true, speed = 3.03, bezier = "almostLinear" })

-- Layer surfaces (bar, rofi, notifications) fade in/out smoothly,
-- e.g. when coming back from the lock screen.
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 4, bezier = "wind" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 3, bezier = "wind" })

-- iOS-like unlock animation for app menus (rofi and other layers)
hl.curve("iosIn", { type = "bezier", points = { { 0.34, 1.56 }, { 0.64, 1.0 } } })
hl.animation({ leaf = "layersIn", enabled = true, speed = 5, bezier = "iosIn", style = "popin 82%" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 4, bezier = "winOut", style = "fade" })
