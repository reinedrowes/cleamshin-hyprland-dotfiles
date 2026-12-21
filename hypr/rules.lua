-- Cleamshin window and layer rules
-- https://wiki.hypr.land/configuring/core/rules/

hl.window_rule({
    name = "suppress-maximize",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name = "pavucontrol",
    match = { class = "^(pavucontrol)$" },
    float = true,
    center = true,
})

hl.window_rule({
    name = "nm-connection-editor",
    match = { class = "^(nm-connection-editor)$" },
    float = true,
    center = true,
})

hl.window_rule({
    name = "quickshell-settings",
    match = { class = "^(org\\.quickshell)$" },
    float = true,
    center = true,
})

hl.window_rule({
    name = "picture-in-picture",
    match = { title = "^(Picture-in-Picture)$" },
    float = true,
    pin = true,
})

-- Acrylic blur behind Waybar (it has a semi-transparent background).
hl.layer_rule({
    name = "blur-waybar",
    match = { namespace = "^waybar$" },
    blur = true,
    ignore_alpha = 0.3,
})
