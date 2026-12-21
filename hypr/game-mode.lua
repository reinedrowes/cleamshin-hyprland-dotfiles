-- Cleamshin game mode
-- When game_mode is 1, all Hyprland animations and blur are disabled.
local home = os.getenv("HOME") or ""
local cfg = (os.getenv("XDG_CONFIG_HOME") or (home .. "/.config")) .. "/cleamshin"

local f = io.open(cfg .. "/game_mode", "r")
if f then
    local value = f:read("*l")
    f:close()
    if value and value:match("1") then
        hl.config({
            animations = { enabled = false },
            decoration = { blur = { enabled = false } },
        })
    end
end
