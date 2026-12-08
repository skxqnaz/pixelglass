--  ____  _          _  ____ _
-- |  _ \(_)_  _____| |/ ___| | __ _ ___ ___
-- | |_) | \ \/ / _ \ | |  _| |/ _` / __/ __|
-- |  __/| |>  <  __/ | |_| | | (_| \__ \__ \
-- |_|   |_/_/\_\___|_|\____|_|\__,_|___/___/
--
-- PixelGlass — Hyprland (config Lua, Hyprland >= 0.55)
-- Pixel art + verre dépoli façon macOS.
-- Tes réglages perso : ~/.config/hypr/user.lua (chargé à la fin, jamais écrasé).

local home   = os.getenv("HOME")
local bin    = home .. "/.local/bin/"

-- Palette (même que la barre, le dock, rofi, swaync…)
local C = {
    cream  = "fff6ea",
    peach  = "f2a07b",
    pink   = "ff7b9c",
    gold   = "ffd479",
    lilac  = "a98bff",
    ink    = "140f26",
}

---------------------------------------------------------------- PROGRAMMES
local terminal    = "kitty"
local fileManager = "thunar"
local browser     = bin .. "pixelglass-void"
local launcher    = bin .. "pixelglass-launcher"

---------------------------------------------------------------- ÉCRANS
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})

---------------------------------------------------------------- ENVIRONNEMENT
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("XCURSOR_THEME", "Adwaita")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "gtk3")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("PATH", bin .. ":" .. (os.getenv("PATH") or "/usr/bin"))

---------------------------------------------------------------- DÉMARRAGE
hl.on("hyprland.start", function()
    hl.exec_cmd(bin .. "pixelglass-session")
end)

---------------------------------------------------------------- LOOK
hl.config({
    general = {
        gaps_in     = 6,
        gaps_out    = { top = 8, right = 14, bottom = 14, left = 14 },
        border_size = 2,
        col = {
            active_border   = { colors = { "rgba(" .. C.peach .. "ee)", "rgba(" .. C.pink .. "ee)", "rgba(" .. C.lilac .. "ee)" }, angle = 45 },
            inactive_border = "rgba(fff6ea22)",
        },
        resize_on_border = true,
        allow_tearing    = false,
        layout           = "dwindle",
    },

    decoration = {
        rounding       = 14,
        rounding_power = 4,   -- coins « squircle » façon macOS

        active_opacity   = 1.0,
        inactive_opacity = 0.96,

        shadow = {
            enabled      = true,
            range        = 22,
            render_power = 3,
            offset       = "0 6",
            color          = "rgba(140f2666)",
            color_inactive = "rgba(140f2633)",
        },

        -- Verre dépoli (barre, dock, lanceur, centre de contrôle)
        blur = {
            enabled    = true,
            size       = 7,
            passes     = 3,
            noise      = 0.035,   -- grain léger, ça matche le pixel art
            contrast   = 1.05,
            brightness = 1.0,
            vibrancy   = 0.25,
            popups     = true,
            new_optimizations = true,
        },

        dim_special = 0.25,
    },

    animations = { enabled = true },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
        disable_splash_rendering = true,
        focus_on_activate       = true,
        animate_manual_resizes  = true,
        background_color        = "rgb(1b1530)",
    },

    ecosystem = {
        no_update_news    = true,
        no_donation_nag   = true,
    },

    dwindle = { preserve_split = true },

    layers = { allow_new_top_layers_over_existing_fullscreen = true },
})

---------------------------------------------------------------- ANIMATIONS (ressorts doux, façon macOS)
hl.curve("easeOutQuint", { type = "bezier", points = { {0.23, 1},    {0.32, 1} } })
hl.curve("linear",       { type = "bezier", points = { {0, 0},       {1, 1} } })
hl.curve("almostLinear", { type = "bezier", points = { {0.5, 0.5},   {0.75, 1} } })
hl.curve("quick",        { type = "bezier", points = { {0.15, 0},    {0.1, 1} } })
hl.curve("mac",          { type = "bezier", points = { {0.32, 0.72}, {0, 1} } })
hl.curve("bouncy",       { type = "spring", mass = 1, stiffness = 260, damping = 21 })
hl.curve("easy",         { type = "spring", mass = 1, stiffness = 238.1191, damping = 24.21279333 })

hl.animation({ leaf = "global",        enabled = true, speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true, speed = 5.4,  bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true, speed = 4.8,  spring = "easy" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 4.2,  spring = "bouncy", style = "popin 82%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 1.6,  bezier = "mac",    style = "popin 86%" })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = 1.7,  bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 1.5,  bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true, speed = 3.0,  bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true, speed = 3.8,  bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 4.0,  bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 1.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 1.8,  bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.4,  bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 3.2,  bezier = "mac", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3.0, bezier = "mac", style = "slidevert" })
hl.animation({ leaf = "zoomFactor",    enabled = true, speed = 7,    bezier = "quick" })

---------------------------------------------------------------- CLAVIER / PAVÉ TACTILE
hl.config({
    input = {
        kb_layout  = "fr",
        kb_variant = "",
        kb_options = "",
        numlock_by_default = true,
        follow_mouse = 1,
        sensitivity  = 0,
        touchpad = {
            natural_scroll       = true,   -- défilement « naturel » comme sur Mac
            ["tap-to-click"]     = true,
            disable_while_typing = true,
            clickfinger_behavior = true,   -- clic 2 doigts = clic droit
            scroll_factor        = 0.6,
        },
    },
    cursor = { hide_on_key_press = true },
})

-- 3 doigts gauche/droite = changer de bureau
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

---------------------------------------------------------------- RACCOURCIS
local SUPER = "SUPER"

local function exec(cmd) return hl.dsp.exec_cmd(cmd) end

hl.bind(SUPER .. " + Return",      exec(terminal))
hl.bind(SUPER .. " + space",       exec(launcher))
hl.bind(SUPER .. " + E",           exec(fileManager))
hl.bind(SUPER .. " + B",           exec(browser))
hl.bind(SUPER .. " + P",           exec(bin .. "pixelglass-prism"))
hl.bind(SUPER .. " + A",           exec(bin .. "pixelglass-spotify"))
hl.bind(SUPER .. " + SHIFT + A",   exec(bin .. "pixelglass-spotify-lite"))
hl.bind(SUPER .. " + SHIFT + M",   exec(bin .. "pixelglass-music-widget --toggle"))
hl.bind(SUPER .. " + X",           exec("code"))                                  -- PixelGlass Code
hl.bind(SUPER .. " + C",           exec(bin .. "pixelglass-claude-code"))          -- Claude Code
hl.bind(SUPER .. " + SHIFT + C",   exec(bin .. "pixelglass-ask"))                  -- question rapide
hl.bind(SUPER .. " + ALT + C",     exec(bin .. "pixelglass-claude"))               -- claude.ai
hl.bind(SUPER .. " + Q",           hl.dsp.window.close())
hl.bind(SUPER .. " + W",           hl.dsp.window.close())
hl.bind(SUPER .. " + F",           hl.dsp.window.fullscreen())
hl.bind(SUPER .. " + M",           hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind(SUPER .. " + T",           hl.dsp.window.float({ action = "toggle" }))
hl.bind(SUPER .. " + J",           hl.dsp.layout("togglesplit"))
hl.bind(SUPER .. " + L",           exec("loginctl lock-session"))
hl.bind(SUPER .. " + N",           exec("swaync-client -t -sw"))
hl.bind(SUPER .. " + V",           exec(bin .. "pixelglass-clipboard"))
hl.bind(SUPER .. " + Escape",      exec(bin .. "pixelglass-power"))
hl.bind(SUPER .. " + comma",       exec(bin .. "pixelglass-settings"))
hl.bind(SUPER .. " + D",           exec(bin .. "pixelglass-dock --toggle"))
hl.bind(SUPER .. " + SHIFT + W",   exec(bin .. "pixelglass-sky --next"))
hl.bind(SUPER .. " + SHIFT + R",   hl.dsp.reload_config())
hl.bind(SUPER .. " + Tab",         hl.dsp.window.cycle_next())

-- Captures d'écran (fichier dans ~/Images/Captures + presse-papiers)
hl.bind("Print",                   exec(bin .. "pixelglass-shot screen"))
hl.bind(SUPER .. " + SHIFT + S",   exec(bin .. "pixelglass-shot area"))
hl.bind(SUPER .. " + Print",       exec(bin .. "pixelglass-shot window"))

-- Focus / déplacement avec les flèches
for _, d in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(SUPER .. " + " .. d,             hl.dsp.focus({ direction = d }))
    hl.bind(SUPER .. " + SHIFT + " .. d,     hl.dsp.window.move({ direction = d }))
end

-- Bureaux : SUPER + touches de la rangée du haut (codes physiques → OK en AZERTY)
for i = 1, 10 do
    local key = "code:" .. (9 + i)   -- code:10 = touche « 1/& » … code:19 = « 0/à »
    hl.bind(SUPER .. " + " .. key,             hl.dsp.focus({ workspace = i }))
    hl.bind(SUPER .. " + SHIFT + " .. key,     hl.dsp.window.move({ workspace = i }))
end

-- Bureau « tiroir » (scratchpad)
hl.bind(SUPER .. " + S",           hl.dsp.workspace.toggle_special("tiroir"))
hl.bind(SUPER .. " + ALT + S",     hl.dsp.window.move({ workspace = "special:tiroir" }))

-- Molette + SUPER = bureaux
hl.bind(SUPER .. " + mouse_down",  hl.dsp.focus({ workspace = "e+1" }))
hl.bind(SUPER .. " + mouse_up",    hl.dsp.focus({ workspace = "e-1" }))

-- Déplacer / redimensionner à la souris
hl.bind(SUPER .. " + mouse:272",   hl.dsp.window.drag(),   { mouse = true })
hl.bind(SUPER .. " + mouse:273",   hl.dsp.window.resize(), { mouse = true })

-- Touches multimédia du portable (avec petite bulle pixel via pixelglass-osd)
local osd = bin .. "pixelglass-osd "
hl.bind("XF86AudioRaiseVolume",  exec(osd .. "vol-up"),     { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  exec(osd .. "vol-down"),   { locked = true, repeating = true })
hl.bind("XF86AudioMute",         exec(osd .. "vol-mute"),   { locked = true })
hl.bind("XF86AudioMicMute",      exec(osd .. "mic-mute"),   { locked = true })
hl.bind("XF86MonBrightnessUp",   exec(osd .. "light-up"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", exec(osd .. "light-down"), { locked = true, repeating = true })
hl.bind("XF86AudioNext",  exec("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", exec("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  exec("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  exec("playerctl previous"),   { locked = true })

---------------------------------------------------------------- RÈGLES DE FENÊTRES
hl.window_rule({
    name  = "pixelglass-ignore-maximize",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name  = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

-- Petits utilitaires en fenêtres flottantes centrées
hl.window_rule({
    name  = "pixelglass-float-tools",
    match = { class = "^(org\\.pulseaudio\\.pavucontrol|pavucontrol|\\.?blueman-manager.*|nm-connection-editor|nwg-look|nwg-displays|org\\.gnome\\.Calculator|file-roller|xdg-desktop-portal-gtk|hyprland-share-picker|pixelglass-float)$" },
    float  = true,
    center = true,
    size   = "860 560",
})

hl.window_rule({
    name  = "pixelglass-terminal-glass",
    match = { class = "^(kitty)$" },
    opacity = "0.94 0.88",
})

hl.window_rule({
    name  = "pixelglass-pip",
    match = { title = "^(Picture-in-Picture|Picture in picture|Incrustation vidéo)$" },
    float = true,
    pin   = true,
    size  = "480 270",
    move  = "monitor_w-500 monitor_h-300",
})

-- Spotify légèrement translucide (verre), Spotify Lite en mini-lecteur flottant
hl.window_rule({
    name  = "pixelglass-spotify-glass",
    match = { class = "^([Ss]potify)$" },
    opacity = "0.97 0.92",
})
hl.window_rule({
    name  = "pixelglass-spotify-lite",
    match = { class = "^(pixelglass-spotify-lite)$" },
    float  = true,
    center = true,
    size   = "960 600",
})

-- Claude Code : terminal flottant
hl.window_rule({
    name  = "pixelglass-claude-code",
    match = { class = "^(pixelglass-claude-code)$" },
    float  = true,
    center = true,
    size   = "1100 720",
})

-- Les lecteurs vidéo ne passent jamais en veille
hl.window_rule({
    name  = "pixelglass-video-idle",
    match = { class = "^(prism|PRISM|mpv)$" },
    idle_inhibit = "fullscreen",
})

---------------------------------------------------------------- VERRE SUR LES CALQUES
local glass = { "waybar", "nwg-dock", "rofi", "swaync-control-center", "swaync-notification-window", "pixelglass-osd", "pixelglass-widget", "wvkbd" }
for _, ns in ipairs(glass) do
    hl.layer_rule({
        name         = "glass-" .. ns,
        match        = { namespace = "^" .. ns .. "$" },
        blur         = true,
        ignore_alpha = 0.12,
    })
end

hl.layer_rule({
    name  = "no-anim-selection",
    match = { namespace = "^(selection|hyprpicker)$" },
    no_anim = true,
})

---------------------------------------------------------------- MODE TABLETTE
-- pixelglass-tablet on|off|toggle  (ou le bouton dans la barre / le centre de contrôle)
-- L'état est gardé dans ~/.local/state/pixelglass/ : il survit aux rechargements.
local state = home .. "/.local/state/pixelglass/"
local function readState(name)
    local fh = io.open(state .. name, "r")
    if not fh then return nil end
    local v = fh:read("l")
    fh:close()
    return v
end

-- Écran tactile : glisser depuis le bord pour changer de bureau, curseur caché au toucher
hl.config({
    gestures = { workspace_swipe_touch = true },
    cursor   = { hide_on_touch = true },
})

-- Rotation (pixelglass-rotate) : écran + tactile tournent ensemble
local rot = tonumber(readState("rotation") or "0") or 0
local rotOut = readState("rotation-output")
if rot ~= 0 and rotOut and rotOut ~= "" then
    hl.monitor({ output = rotOut, mode = "preferred", position = "auto", scale = "auto", transform = rot })
    hl.config({ input = { touchdevice = { transform = rot, output = rotOut } } })
end

if readState("tablet-mode") == "on" then
    hl.config({
        general = {
            gaps_in     = 8,
            gaps_out    = { top = 10, right = 16, bottom = 16, left = 16 },
            border_size = 3,
            extend_border_grab_area = 30,   -- bords de fenêtre faciles à attraper au doigt
        },
        decoration = { rounding = 20 },
        input = { touchpad = { scroll_factor = 0.8 } },
        cursor = { hide_on_touch = true, inactive_timeout = 3 },
    })
    -- en tablette, les fenêtres (non flottantes) s'ouvrent en grand, une appli à la fois comme sur iPad
    hl.window_rule({
        name  = "pixelglass-tablet-maximize",
        match = { float = false },
        maximize = true,
    })
end

-- Charnière / capteur « mode tablette » des PC 2-en-1 : bascule automatique
hl.bind("switch:on:Tablet Mode Switch",  exec(bin .. "pixelglass-tablet on"),  { locked = true })
hl.bind("switch:off:Tablet Mode Switch", exec(bin .. "pixelglass-tablet off"), { locked = true })
hl.bind(SUPER .. " + K",                 exec(bin .. "pixelglass-keyboard toggle"))
hl.bind(SUPER .. " + SHIFT + T",         exec(bin .. "pixelglass-tablet toggle"))

---------------------------------------------------------------- PERSO
-- Ajoute tes propres réglages dans ~/.config/hypr/user.lua
local userCfg = home .. "/.config/hypr/user.lua"
local f = io.open(userCfg, "r")
if f then
    f:close()
    dofile(userCfg)
end
