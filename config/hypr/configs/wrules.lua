-- wrules.lua
-- Depends on variables from configs.lua (must be loaded first).
-- See https://wiki.hypr.land/Configuring/Window-Rules/

local function float_center(class)
    hl.window_rule({
        match = { class = class },
        float = true,
        center = true,
    })
end

float_center("org.kde.polkit-kde-authentication-agent-1")
float_center("xfce-polkit")
float_center("pavucontrol")
float_center("org.pulseaudio.pavucontrol")
float_center("nwg-look")
float_center("qt5ct")
float_center("qt6ct")
float_center("file-roller")
float_center("org.gnome.FileRoller")
float_center("hyprland-share-picker")
float_center("[Kk]vantummanager")
float_center("[Ll]xappearance")
float_center("eog")
float_center("[Gg]nome-disks")
float_center("org.kde.kcalc")
float_center("org.telegram.desktop")
float_center("org.kde.partitionmanager")
float_center("org.kde.gwenview")
float_center("org.localsend.localsend_app")
float_center("com.gabm.satty")
float_center("satty")
float_center("org.gnome.Nautilus")
float_center("com.heroicgameslauncher.hgl")
float_center("[Ss]team")
float_center("xdg-desktop-portal-gtk")
float_center("electron")
float_center("Sign in - Google Accounts")

-- Specific titles
hl.window_rule({ match = { title = "^(Authentication Required)$" }, float = true, center = true })

-- File manager progress dialogs
hl.window_rule({ match = { class = "^([Tt]hunar)$", title = "^(File Operation Progress)$" }, float = true, center = true })
hl.window_rule({ match = { class = "^([Tt]hunar)$", title = "^(Confirm to replace files)$" }, float = true, center = true })

-- settings app
hl.window_rule({ match = { class = "^(dev.shellninja.hypr-settings)$" }, float = true, center = true })
hl.window_rule({
    match = { class = "^(org.quickshell)$", title = "^(Hyprland & Quickshell Settings)$" },
    float = true,
    center = true,
    size = "1220 800",
})

-- pkgupdate GUI and welcome app
float_center("dev.shellninja.pkgupdate")
hl.window_rule({
    match = { class = "^(dev.shellninja.pkgupdate)$" },
    float = true,
    center = true,
    size =
    "monitor_w*0.48 monitor_h*0.80"
})
hl.window_rule({
    match = { class = "^(org.quickshell)$", title = "^(System Package Updater)$" },
    float = true,
    center = true,
    size = "920 740",
})
hl.window_rule({
    match = { class = "^(dev.shellninja.welcome)$" },
    float = true,
    center = true,
    size =
    "monitor_w*0.40 monitor_h*0.80"
})
hl.window_rule({
    match = { class = "^(org.quickshell)$", title = "^(Welcome to Hyprconf)$" },
    float = true,
    center = true,
    size = "920 660",
})
hl.window_rule({
    match = { title = "^(System Update)$" },
    float = true,
    center = true,
    size =
    "monitor_w*0.48 monitor_h*0.80"
})

-- Kitty titles
hl.window_rule({ match = { class = "^(kitty)$", title = "^(main)$" }, tile = true })
hl.window_rule({ match = { class = "^(kitty)$", title = "^(update|floating|yazi|monitor|browser|ide)$" }, float = true })
hl.window_rule({ match = { class = "^(kitty)$", title = "^(yazi|update|browser|ide)$" }, center = true })

-- Size rules
hl.window_rule({ match = { class = "^([Kk]vantummanager)$" }, size = "monitor_w*0.55 monitor_h*0.75" })
hl.window_rule({ match = { class = "^([Ll]xappearance)$" }, size = "monitor_w*0.55 monitor_h*0.75" })
hl.window_rule({ match = { class = "^(nwg-look)$" }, size = "monitor_w*0.55 monitor_h*0.75" })
hl.window_rule({ match = { class = "^(eog)$" }, size = "monitor_w*0.55 monitor_h*0.75" })
hl.window_rule({ match = { class = "^([Tt]hunar)$" }, size = "monitor_w*0.55 monitor_h*0.75" })
hl.window_rule({ match = { class = "^(xdg-desktop-portal-gtk)$" }, size = "monitor_w*0.7 monitor_h*0.7" })
hl.window_rule({ match = { class = "^(pavucontrol|org.pulseaudio.pavucontrol)$" }, size = "monitor_w*0.6 monitor_h*0.7" })
hl.window_rule({ match = { class = "^(kitty)$", title = "^(update)$" }, size = "monitor_w*0.7 monitor_h*0.8" })
hl.window_rule({ match = { class = "^(kitty)$", title = "^(yazi)$" }, size = "monitor_w*0.6 monitor_h*0.6" })
hl.window_rule({ match = { class = "^(kitty)$", title = "^(monitor)$" }, size = "monitor_w*0.5 monitor_h*0.55" })
hl.window_rule({ match = { class = "^(kitty)$", title = "^(browser)$" }, size = "monitor_w*0.5 monitor_h*0.6" })
hl.window_rule({ match = { class = "^(kitty)$", title = "^(ide)$" }, size = "monitor_w*0.35 monitor_h*0.4" })
hl.window_rule({ match = { class = "^(kitty)$", title = "^(floating)$" }, size = "monitor_w*0.55 monitor_h*0.75" })
hl.window_rule({ match = { class = "^(com.obsproject.Studio)$" }, size = "monitor_w*0.5 monitor_h*0.7" })
hl.window_rule({ match = { class = "^(org.telegram.desktop)$" }, size = "monitor_w*0.6 monitor_h*0.8" })
hl.window_rule({ match = { class = "^(org.kde.gwenview)$" }, size = "monitor_w*0.6 monitor_h*0.8" })
hl.window_rule({ match = { class = "^(org.kde.partitionmanager)$" }, size = "monitor_w*0.5 monitor_h*0.6" })
hl.window_rule({ match = { class = "^(org.kde.kcalc)$" }, size = "monitor_w*0.3 monitor_h*0.55" })
hl.window_rule({ match = { class = "^(xfce-polkit)$" }, size = "monitor_w*0.3 monitor_h*0.2" })
hl.window_rule({ match = { class = "^(localsend)$" }, size = "monitor_w*0.4 monitor_h*0.4" })
hl.window_rule({ match = { class = "^(com\\.gabm\\.satty|satty)$" }, size = "monitor_w*0.75 monitor_h*0.75" })
hl.window_rule({ match = { class = "^(hyprland-share-picker)$" }, size = "monitor_w*0.3 monitor_h*0.2" })

-- ── Opacity Rules ─────────────────────────────────────────────────────────────
-- Syntax: opacity = "active inactive [fullscreen]"
-- Use "override" to force absolute values instead of multipliers

hl.window_rule({
    match = { tag = "file-manager" },
    opacity = string.format("%.1f %.1f", opacity_act, opacity_deact)
})

hl.window_rule({
    match = { tag = "browser" },
    opacity = string.format("1.0 %.1f", opacity_deact)
})

-- Workspace assignment
hl.window_rule({ match = { class = "^(kitty)$", title = "^(main)$" }, workspace = "1" })
hl.window_rule({ match = { tag = "browser" }, workspace = "2" })
hl.window_rule({ match = { tag = "ide" }, workspace = "3" })
hl.window_rule({ match = { class = "^(com.obsproject.Studio)$" }, workspace = "3" })

-- Special workspace exposed
hl.workspace_rule({
    workspace = "special:exposed",
    gaps_out = 60,
    gaps_in = 30,
    border_size = 5,
    no_border = false, -- Correct: Use no_border (false means keep borders)
    no_shadow = true,  -- Correct: Use no_shadow (true means disable shadows)
    -- decorate = true,  -- Optional: Explicitly enable decorations if disabled globally
})

-- Layer rules
hl.layer_rule({ 
    match = { namespace = "gtk-layer-shell$" },
    blur = true,
    ignore_alpha = 0.5,
})


-- Define persistent workspaces
hl.workspace_rule({ workspace = "1", persistent = true })
hl.workspace_rule({ workspace = "2", persistent = true })
hl.workspace_rule({ workspace = "3", persistent = true })
hl.workspace_rule({ workspace = "4", persistent = true })
hl.workspace_rule({ workspace = "5", persistent = true })

-- Quickshell backdrop blur (follows Hyprland Core decoration.lua blur.enabled)
do
    local home = os.getenv("HOME") or ""
    local blur_on = true
    local df = io.open(home .. "/.hyprconf/hypr/configs/decoration.lua", "r")
    if df then
        local draw = df:read("*a") or ""
        df:close()
        local b = draw:match("blur%s*=%s*{.-enabled%s*=%s*(%a+)")
        if b ~= nil then
            blur_on = (b == "true")
        end
    end
    hl.layer_rule({
        match = { namespace = "^(quickshell-.*|quickshell|dock|bar-polkit|hyprconf-(bar|keybinds-hud|switcher|widgets)|screenshot-studio|wallpaper-studio)$" },
        no_anim = true,
        blur = blur_on,
        blur_popups = blur_on,
        ignore_alpha = 0.2,
    })
end

-- ── Gaming & Low-Latency Direct Scanout Rules ─────────────────────────────
hl.window_rule({
    match = { class = "^(steam_app_.*|gamescope|wine|lutris|heroic|Minecraft.*|cs2|dota2|osu!)$" },
    immediate = true,
})

-- ── Show Me The Key (Tutorial Keystroke Overlay) ─────────────────────────
hl.window_rule({
    match = { class = "^(one\\.alynx\\.showmethekey)$", title = "^(Show Me The Key)$" },
    float = true,
    center = true,
})

hl.window_rule({
    match = { class = "^(one\\.alynx\\.showmethekey)$", title = "^(Floating Window - Show Me The Key)$" },
    float = true,
    pin = true,
    no_focus = true,
    no_blur = true,
    no_shadow = true,
    border_size = 0,
    move = "monitor_w*0.5-window_w*0.5 monitor_h-window_h-88",
})

