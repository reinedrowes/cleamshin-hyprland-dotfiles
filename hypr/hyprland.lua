-- Cleamshin - Hyprland configuration entry point
-- Requires Hyprland 0.55+ (Lua config).
-- https://wiki.hypr.land/
--
-- Everything is split into small modules:
--   monitors.lua     monitor layout and scale
--   environment.lua  environment variables
--   appearance.lua   gaps, rounding, blur, input, gestures
--   animations.lua   curves and animation styles (slide windowsIn/Out)
--   keybinds.lua     all keybinds
--   rules.lua        window / layer rules
--   autostart.lua    start-up services
--   theme.lua        loads the active palette from themes/

local home = os.getenv("HOME") or ""
local cfg = (os.getenv("XDG_CONFIG_HOME") or (home .. "/.config")) .. "/cleamshin"

-- Make this directory a Lua module root so the config can be split into
-- files and loaded with require("name") / require("themes.name").
package.path = cfg .. "/hypr/?.lua;" .. package.path

-- Palette first, then the rest
require("theme")
require("monitors")
require("environment")
require("appearance")
require("animations")
require("keybinds")
require("rules")
require("autostart")
require("game-mode")
