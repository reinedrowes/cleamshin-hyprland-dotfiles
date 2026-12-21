-- Cleamshin theme loader
-- Reads current_theme, loads the matching palette from hypr/themes and
-- applies the accent colors to Hyprland.

local home = os.getenv("HOME") or ""
local cfg = (os.getenv("XDG_CONFIG_HOME") or (home .. "/.config")) .. "/cleamshin"

local name = "aurora"
local state = io.open(cfg .. "/current_theme", "r")
if state then
    local line = state:read("*l")
    state:close()
    if line and line:match("%S") then
        name = line:gsub("%s+", "")
    end
end

local ok, theme = pcall(require, "themes." .. name)
if not ok then
    theme = require("themes.aurora")
end

local function rgba(hex, alpha)
    return "rgba(" .. hex:gsub("#", "") .. (alpha or "ff") .. ")"
end

hl.config({
    general = {
        col = {
            active_border = rgba(theme.accent, "ee"),
            inactive_border = rgba(theme.muted, "44"),
        },
    },
    decoration = {
        shadow = {
            color = rgba("#000000", "55"),
        },
    },
})

return theme
