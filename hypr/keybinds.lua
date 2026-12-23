-- Cleamshin keybinds
-- https://wiki.hypr.land/configuring/core/binds/

local home = os.getenv("HOME") or ""
local config_home = os.getenv("XDG_CONFIG_HOME") or (home .. "/.config")
local cfg = config_home .. "/cleamshin"
local scripts = cfg .. "/hypr/scripts"
local rofi = cfg .. "/rofi"

local mod = "SUPER"
local terminal = "kitty"
local fileManager = "cleamshin-files-gui"
local browser = "firefox"

-----------------
---- APPS -------
-----------------

hl.bind(mod .. " + T", hl.dsp.exec_cmd(terminal))
hl.bind(mod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mod .. " + B", hl.dsp.exec_cmd(browser))
hl.bind(mod .. " + C", hl.dsp.exec_cmd("yapfast"))
hl.bind(mod .. " + SHIFT + B", hl.dsp.exec_cmd(scripts .. "/bar-switch.sh toggle"))
hl.bind(mod .. " + K", hl.dsp.exec_cmd("qs ipc -c cleamshin call cleamshin openSettings keys"))
hl.bind(mod .. " + SHIFT + U", hl.dsp.exec_cmd(scripts .. "/utils-menu.sh"))
hl.bind(mod .. " + SHIFT + G", hl.dsp.exec_cmd(scripts .. "/game-mode.sh toggle"))
hl.bind(mod .. " + SHIFT + M", hl.dsp.exec_cmd(scripts .. "/dnd.sh toggle"))
hl.bind(mod .. " + W", hl.dsp.exec_cmd("qs ipc -c cleamshin call cleamshin openIsland wallpaper"))

-- Island settings / dock
hl.bind(mod .. " + SHIFT + comma", hl.dsp.exec_cmd("qs ipc -c cleamshin call cleamshin toggleSettings"))
hl.bind(mod .. " + CTRL + D", hl.dsp.exec_cmd("qs ipc -c cleamshin call cleamshin toggleDock"))

-- Rofi launcher (grid) - toggles open/closed
hl.bind(mod .. " + A", hl.dsp.exec_cmd(rofi .. "/launch.sh"))
hl.bind(mod .. " + Space", hl.dsp.exec_cmd("qs ipc -c cleamshin call cleamshin toggleMenu"))
hl.bind(mod .. " + Escape", hl.dsp.exec_cmd(rofi .. "/powermenu.sh"))
hl.bind(mod .. " + V", hl.dsp.exec_cmd(rofi .. "/clipboard.sh"))

-- Theme switcher / bar reload
hl.bind(mod .. " + SHIFT + T", hl.dsp.exec_cmd("qs ipc -c cleamshin call cleamshin openIsland theme"))
hl.bind(mod .. " + SHIFT + R", hl.dsp.exec_cmd(scripts .. "/reload-bar.sh"))

----------------------------
---- WINDOW MANAGEMENT -----
----------------------------

hl.bind(mod .. " + Q", hl.dsp.window.close())
hl.bind(mod .. " + SHIFT + Q", hl.dsp.exit())
hl.bind(mod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind(mod .. " + SHIFT + Space", hl.dsp.window.float({ action = "toggle" }))
-- Free window mode: float it, then move/resize freely (mouse or CTRL+arrows)
hl.bind(mod .. " + D", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + SHIFT + D", hl.dsp.window.center())
hl.bind(mod .. " + Y", hl.dsp.window.pseudo())
hl.bind(mod .. " + P", hl.dsp.exec_cmd("wlogout -l '" .. config_home .. "/wlogout/layout' -C '" .. config_home .. "/wlogout/style.css' -b 5 -c 16 -r 16 -m 64"))
hl.bind(mod .. " + O", hl.dsp.layout("togglesplit"))
hl.bind(mod .. " + L", hl.dsp.exec_cmd(scripts .. "/lock.sh"))
hl.bind(mod .. " + CTRL + L", hl.dsp.exec_cmd(scripts .. "/lock.sh"))

----------------------------
---- FOCUS / MOVE / RESIZE --
----------------------------

local directions = { "left", "right", "up", "down" }
for _, dir in ipairs(directions) do
    hl.bind(mod .. " + " .. dir, hl.dsp.focus({ direction = dir }))
    hl.bind(mod .. " + SHIFT + " .. dir, hl.dsp.window.move({ direction = dir }))
    hl.bind(mod .. " + ALT + " .. dir, hl.dsp.window.swap({ direction = dir }))
end

local resizes = {
    left = { x = -40, y = 0 },
    right = { x = 40, y = 0 },
    up = { x = 0, y = -40 },
    down = { x = 0, y = 40 },
}
for dir, amount in pairs(resizes) do
    hl.bind(mod .. " + CTRL + " .. dir, hl.dsp.window.resize(amount), { repeating = true })
end

-- Vim-style aliases (H/J). K opens the keybinds menu and L locks the
-- session, so they are not reused for focus.
local vimKeys = { H = "left", J = "down" }
for key, dir in pairs(vimKeys) do
    hl.bind(mod .. " + " .. key, hl.dsp.focus({ direction = dir }))
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ direction = dir }))
end

----------------------------
---- WORKSPACES -------------
----------------------------

for i = 1, 10 do
    local key = i % 10 -- workspace 10 lives on the 0 key
    hl.bind(mod .. " + " .. key, hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Scratchpad
hl.bind(mod .. " + S", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through workspaces
hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Drag / resize with the mouse
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

----------------------------
---- MEDIA / HARDWARE ------
----------------------------

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

----------------------------
---- SCREENSHOTS -----------
----------------------------

hl.bind("Print", hl.dsp.exec_cmd(scripts .. "/screenshot.sh region"))
hl.bind("SHIFT + Print", hl.dsp.exec_cmd(scripts .. "/screenshot.sh full"))
hl.bind(mod .. " + Print", hl.dsp.exec_cmd(scripts .. "/screenshot.sh save"))
