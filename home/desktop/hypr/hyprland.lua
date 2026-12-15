-- ╭──────────────────────────────────────────────────────────────────────────╮
-- │ Hyprland 0.57 · Lua config · ~/nixos-config/home/desktop/hypr            │
-- │ Minimal Kanagawa on black · quickshell · rofi · mako · hyprlock          │
-- │ Tuned for speed on Intel UHD: light blur, no glow, short animations.     │
-- ╰──────────────────────────────────────────────────────────────────────────╯

local HOME = os.getenv("HOME")
local dsp, win = hl.dsp, hl.dsp.window

-------------------------------------------------------------------------------
-- Monitors
-------------------------------------------------------------------------------
-- Unknown outputs: preferred mode to the right of the laptop.
hl.monitor({ output = "", mode = "preferred", position = "auto-right", scale = 1 })
-- Laptop panel: let the EDID pick the mode. The T14s panel is 1920x1080 —
-- forcing 1920x1200 (the old config) is what caused the black side bars.
hl.monitor({ output = "eDP-1", mode = "preferred", position = "0x0", scale = 1 })
-- Desktop monitor (matched without serial: HDMI reports a placeholder one).
hl.monitor({ output = "desc:GIGA-BYTE TECHNOLOGY CO. LTD. AORUS FO32U2P",
    mode = "3840x2160@240", position = "auto-right", scale = 1.5 })

-------------------------------------------------------------------------------
-- Environment
-------------------------------------------------------------------------------
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("HYPRSHOT_DIR", HOME .. "/Pictures/Screenshots")

-------------------------------------------------------------------------------
-- Look & feel
-------------------------------------------------------------------------------
-- Kanagawa: crystalBlue focus border, sumiInk inactive, pure black behind.
local LOOK = {
    general = {
        gaps_in = 4, gaps_out = 8, border_size = 1,
        layout = "dwindle", resize_on_border = true, extend_border_grab_area = 12,
        snap = { enabled = true },
        col = { active_border = "rgba(7e9cd8dd)", inactive_border = "rgba(2a2a37ff)" },
    },
    group = { col = { border_active = "rgba(7e9cd8dd)", border_inactive = "rgba(2a2a37ff)" },
              groupbar = { col = { active = "rgba(7e9cd8dd)", inactive = "rgba(2a2a37dd)" },
                           text_color = "rgba(dcd7baff)" } },
    decoration = {
        rounding = 10, rounding_power = 2,
        active_opacity = 1.0, inactive_opacity = 1.0,
        dim_special = 0.5,
        blur = { enabled = true, size = 6, passes = 2, new_optimizations = true, xray = false,
                 popups = false, special = false, noise = 0.01, vibrancy = 0.17 },
        shadow = { enabled = true, range = 12, render_power = 3, color = "rgba(00000099)" },
        glow = { enabled = false },
    },
    misc = { background_color = "rgba(000000ff)" },
}
hl.config(LOOK)

hl.config({
    input = {
        kb_layout = "us", follow_mouse = 1, accel_profile = "flat",
        repeat_rate = 40, repeat_delay = 280,
        touchpad = { natural_scroll = true, tap_to_click = true, disable_while_typing = true,
                     clickfinger_behavior = true, drag_3fg = true, scroll_factor = 0.6 },
    },
    gestures = { workspace_swipe_distance = 280, workspace_swipe_cancel_ratio = 0.15,
                 workspace_swipe_create_new = true },
    dwindle = { preserve_split = true },
    group = { groupbar = { font_family = "JetBrainsMono Nerd Font", font_size = 10, height = 20, rounding = 8,
                           gradients = true, gradient_rounding = 8, indicator_height = 0,
                           gaps_in = 4, gaps_out = 4, keep_upper_gap = false } },
    misc = {
        disable_hyprland_logo = true, disable_splash_rendering = true, force_default_wallpaper = 0,
        animate_manual_resizes = true, animate_mouse_windowdragging = false,
        focus_on_activate = true, mouse_move_enables_dpms = true, key_press_enables_dpms = true,
        middle_click_paste = false, enable_anr_dialog = true,
    },
    cursor = { hide_on_key_press = true, inactive_timeout = 8 },
    binds = { allow_workspace_cycles = true },
    xwayland = { force_zero_scaling = true },
    ecosystem = { no_update_news = true, no_donation_nag = true },
})

-- Animations: springs for anything that moves, quick fades for everything else.
hl.curve("outQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("outExpo",  { type = "bezier", points = { { 0.16, 1 }, { 0.3, 1 } } })
hl.curve("linear",   { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.curve("quick",    { type = "bezier", points = { { 0.15, 0 }, { 0.1, 1 } } })
hl.curve("snappy",   { type = "spring", mass = 1, stiffness = 300, damping = 26 })
hl.curve("bouncy",   { type = "spring", mass = 1, stiffness = 260, damping = 20 })

local anim = {
    { "global",           6,   "bezier", "outQuint" },
    { "border",           3,   "bezier", "outQuint" },
    { "windows",          4,   "spring", "snappy" },
    { "windowsIn",        3.5, "spring", "snappy", "popin 90%" },
    { "windowsOut",       1.5, "bezier", "outExpo", "popin 92%" },
    { "windowsMove",      3.5, "spring", "snappy", "slide" },
    { "fade",             2.5, "bezier", "quick" },
    { "layers",           2.5, "bezier", "outExpo", "fade" },
    { "workspaces",       3.5, "spring", "snappy", "slide" },
    { "specialWorkspace", 3.5, "spring", "snappy", "slidevert" },
}
for _, a in ipairs(anim) do
    local spec = { leaf = a[1], enabled = true, speed = a[2], style = a[5] }
    spec[a[3]] = a[4]
    hl.animation(spec)
end

-- Zen mode (rice-zen): no gaps, no borders, no rounding.
function rice_zen(on)
    if on then
        hl.config({ general = { gaps_in = 0, gaps_out = 0, border_size = 0 },
                    decoration = { rounding = 0, shadow = { enabled = false }, glow = { enabled = false } } })
    else
        hl.config(LOOK)
    end
end

-------------------------------------------------------------------------------
-- Window & layer rules
-------------------------------------------------------------------------------
hl.window_rule({ name = "suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })
hl.window_rule({ name = "idle-inhibit-fullscreen", match = { class = ".*" }, idle_inhibit = "fullscreen" })
hl.window_rule({ name = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true })

local floating = {
    { "^(bt-tui|net-tui|audio-tui|weather)$",                   "900 600" },
    { "^(ai-term)$",                                            "1200 760" },
    { "^(org.pulseaudio.pavucontrol|.blueman-manager-wrapped|nm-connection-editor)$", "860 560" },
    { "^(org.gnome.FileRoller|xdg-desktop-portal-gtk|org.gnome.Loupe)$", nil },
    { "^(com.gabm.satty)$",                                     nil },
}
for i, f in ipairs(floating) do
    hl.window_rule({ name = "float-" .. i, match = { class = f[1] }, float = true, center = true, size = f[2] })
end
hl.window_rule({ name = "file-dialogs",
    match = { title = "^(Open File|Open Files|Save As|Save File|Select a File|Choose Files?|Open Folder|Select Folder).*" },
    float = true, center = true, size = "60% 65%" })
hl.window_rule({ name = "pip", match = { title = "^(Picture[- ]in[- ]Picture)$" },
    float = true, pin = true, keep_aspect_ratio = true, size = "28% 28%", move = "71% 69%" })

-- Light blur behind the bar and menus.
for _, ns in ipairs({ "qs-bar", "rofi", "notifications" }) do
    hl.layer_rule({ name = "blur-" .. ns, match = { namespace = "^" .. ns .. "$" }, blur = true, ignore_alpha = 0.5 })
end
-- Scratch terminal: Super+S drops down a terminal that keeps running.
hl.workspace_rule({ workspace = "special:scratch", on_created_empty = "ghostty --class=scratch" })
hl.layer_rule({ name = "no-anim-selection", match = { namespace = "^(selection|hyprpicker)$" }, no_anim = true })

-------------------------------------------------------------------------------
-- Keybindings — descriptions appear in the cheatsheet (Super + /)
-------------------------------------------------------------------------------
local function bind(keys, action, desc, opts)
    opts = opts or {}
    if desc then opts.description = desc end
    hl.bind(keys, action, opts)
end
local function run(keys, cmd, desc, opts) bind(keys, dsp.exec_cmd(cmd), desc, opts) end

-- Apps
run("SUPER + Return",         "ghostty",                        "Terminal")
run("SUPER + ALT + Return",   "ghostty -e tmux new -A -s Work", "Terminal (tmux Work session)")
run("SUPER + SHIFT + Return", "google-chrome-stable",           "Browser")
run("SUPER + SHIFT + B",      "google-chrome-stable",           "Browser")
run("SUPER + SHIFT + F",      "nautilus",                       "Files")
run("SUPER + A",              "menu-ai",                        "AI apps")

-- Menus & shell
run("SUPER + Space",          "rofi -show drun -theme ~/.config/rofi/launcher.rasi", "App launcher")
run("SUPER + Escape",         "menu-power",                     "Power menu")
run("SUPER + CTRL + V",       "menu-clipboard",                 "Clipboard history")
run("SUPER + SHIFT + W",      "wall",                           "Wallpaper (black or image)")
run("SUPER + slash",          "menu-keys",                      "Keybinding cheatsheet")
run("SUPER + CTRL + W",       "qs ipc call bar toggle wifi",      "Wi-Fi panel")
run("SUPER + CTRL + B",       "qs ipc call bar toggle bluetooth", "Bluetooth panel")
run("SUPER + CTRL + A",       "qs ipc call bar toggle audio",     "Sound panel")
run("SUPER + C",              "qs ipc call bar toggle calendar",  "Calendar")
run("SUPER + I",              "qs ipc call bar toggle agents",    "AI agents panel")
run("SUPER + comma",          "makoctl dismiss",                "Dismiss notification")
run("SUPER + SHIFT + comma",  "makoctl dismiss --all",          "Dismiss all notifications")
run("SUPER + N",              "dnd toggle",                     "Do not disturb")
run("SUPER + CTRL + F",       "focus toggle",                   "Focus timer (25 min, DND)")
run("SUPER + Z",              "rice-zen",                       "Zen mode (no gaps / bar)")
run("SUPER + SHIFT + Space",  "qs ipc call bar toggleBar",      "Toggle bar")
run("SUPER + P",              "hyprpicker -a",                  "Color picker")

-- Session
run("SUPER + CTRL + L",       "pidof hyprlock || hyprlock",     "Lock screen")
run("SUPER + SHIFT + E",      "uwsm stop",                      "Log out")

-- Windows
bind("SUPER + W",       win.close(),                              "Close window")
bind("SUPER + T",       win.float({ action = "toggle" }),         "Toggle floating")
bind("SUPER + F",       win.fullscreen({ mode = "fullscreen" }),  "Fullscreen")
bind("SUPER + ALT + F", win.fullscreen({ mode = "maximized" }),   "Maximize")
bind("SUPER + CTRL + J", dsp.layout("togglesplit"),               "Toggle split direction")
bind("SUPER + O",       win.pin(),                                "Pin floating window")
bind("SUPER + G",       dsp.group.toggle(),                       "Toggle window group")
bind("SUPER + ALT + Tab", dsp.group.next(),                       "Next window in group")
bind("ALT + Tab", function()
    hl.dispatch(win.cycle_next())
    hl.dispatch(win.alter_zorder({ mode = "top" }))
end, "Cycle windows")
bind("SUPER + mouse:272", win.drag(), "Move window (drag)", { mouse = true })
bind("SUPER + mouse:273", win.resize(), "Resize window (drag)", { mouse = true })

local vim = { H = "left", J = "down", K = "up", L = "right" }
local step = { left = { -40, 0 }, right = { 40, 0 }, up = { 0, -40 }, down = { 0, 40 } }
for key, dir in pairs(vim) do
    bind("SUPER + " .. key, dsp.focus({ direction = dir }), "Focus " .. dir)
    bind("SUPER + " .. dir, dsp.focus({ direction = dir }), "Focus " .. dir)
    bind("SUPER + SHIFT + " .. key, win.swap({ direction = dir }), "Swap window " .. dir)
    bind("SUPER + SHIFT + ALT + " .. dir, dsp.workspace.move({ monitor = dir }), "Move workspace to monitor " .. dir)
    if dir == "left" or dir == "right" then
        bind("SUPER + SHIFT + " .. dir, dsp.workspace.move({ monitor = dir }), "Move workspace to monitor " .. dir)
    else
        bind("SUPER + SHIFT + " .. dir, win.swap({ direction = dir }), "Swap window " .. dir)
    end
    local r = win.resize({ x = step[dir][1], y = step[dir][2], relative = true })
    bind("SUPER + ALT + " .. key, r, "Resize " .. dir, { repeating = true })
    bind("SUPER + ALT + " .. dir, r, "Resize " .. dir, { repeating = true })
end

-- Workspaces
for i = 1, 10 do
    bind("SUPER + " .. (i % 10), dsp.focus({ workspace = i }), "Workspace " .. i)
    bind("SUPER + SHIFT + " .. (i % 10), win.move({ workspace = i, follow = true }), "Move window to workspace " .. i)
end
bind("SUPER + Tab", dsp.focus({ workspace = "previous" }), "Previous workspace")
for key, offset in pairs({ right = "+1", left = "-1" }) do
    bind("SUPER + CTRL + " .. key, dsp.focus({ workspace = offset }), "Workspace " .. offset)
    bind("SUPER + CTRL + SHIFT + " .. key, win.move({ workspace = offset, follow = true }), "Move window to workspace " .. offset)
end
bind("SUPER + S", dsp.workspace.toggle_special("scratch"), "Scratch terminal")
bind("SUPER + SHIFT + S", win.move({ workspace = "special:scratch" }), "Send window to scratchpad")
bind("SUPER + mouse_down", dsp.focus({ workspace = "e+1" }))
bind("SUPER + mouse_up", dsp.focus({ workspace = "e-1" }))
hl.gesture({ fingers = 4, direction = "horizontal", action = "workspace" })

-- Media & hardware keys (with a small OSD)
local held = { locked = true, repeating = true }
run("XF86AudioRaiseVolume",  "osd up",          nil, held)
run("XF86AudioLowerVolume",  "osd down",        nil, held)
run("XF86MonBrightnessUp",   "osd bright-up",   nil, held)
run("XF86MonBrightnessDown", "osd bright-down", nil, held)
for key, cmd in pairs({
    XF86AudioMute    = "osd mute",
    XF86AudioMicMute = "osd mic",
    XF86AudioPlay    = "playerctl play-pause",
    XF86AudioPause   = "playerctl play-pause",
    XF86AudioNext    = "playerctl next",
    XF86AudioPrev    = "playerctl previous",
}) do run(key, cmd, nil, { locked = true }) end

-- Capture
run("Print",                    "hyprshot -m region",        "Screenshot region")
run("SHIFT + Print",            "hyprshot -m window",        "Screenshot window")
run("CTRL + Print",             "hyprshot -m output",        "Screenshot screen")
run("SUPER + Print",            "rice-screenshot",           "Screenshot region → annotate")
run("SUPER + SHIFT + R",        "rice-record region",        "Record region (again to stop)")
run("SUPER + CTRL + SHIFT + R", "rice-record screen audio",  "Record screen + audio")

-- Docking / clamshell
local clamshell = HOME .. "/.config/hypr/clamshell.sh "
run("SUPER + CTRL + D", clamshell .. "restore", "Force laptop screen on")
run("switch:on:Lid Switch",  clamshell .. "reconcile", nil, { locked = true })
run("switch:off:Lid Switch", clamshell .. "reconcile", nil, { locked = true })
local function dock_changed(monitor)
    if monitor.name ~= "eDP-1" then hl.exec_cmd(clamshell .. "reconcile") end
end
hl.on("monitor.added", dock_changed)
hl.on("monitor.removed", dock_changed)
-- A config reload re-enables eDP-1; re-apply clamshell state afterwards.
hl.on("config.reloaded", function() hl.exec_cmd(clamshell .. "reconcile") end)

-------------------------------------------------------------------------------
-- Autostart — bar, notifications, idle, clipboard, polkit run as systemd services
-------------------------------------------------------------------------------
hl.on("hyprland.start", function()
    hl.exec_cmd(clamshell .. "reconcile")
    hl.exec_cmd("wall restore")   -- black by default: no wallpaper daemon at all
    hl.exec_cmd("charge-limit restore")   -- your chosen battery charge limit
end)
