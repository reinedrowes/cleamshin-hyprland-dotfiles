-- Cleamshin environment variables
-- https://wiki.hypr.land/configuring/core/environment-variables/

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- The Rust tools are installed into ~/.local/bin. Hyprland does not always
-- inherit that directory in PATH, which breaks Win+E, desktop entries and
-- Quickshell's execDetached calls.
local home = os.getenv("HOME") or ""
local path = os.getenv("PATH") or ""
if home ~= "" and not path:find(home .. "/.local/bin", 1, true) then
    local local_bin = home .. "/.local/bin"
    hl.env("PATH", path ~= "" and (local_bin .. ":" .. path) or local_bin)
end
