-- Hyprland Lua config migrated from hyprland.conf.
-- See https://wiki.hypr.land/Configuring/Start/

------------------
---- MONITORS ----
------------------

hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})

hl.monitor({
    output   = "DP-1",
    mode     = "1920x1080@100.00Hz",
    position = "0x0",
    scale    = 1,
})

hl.monitor({
    output   = "HDMI-A-1",
    mode     = "1920x1080@60.00Hz",
    position = "-1920x0",
    scale    = 1,
})

hl.monitor({
    output   = "HDMI-A-2",
    mode     = "1366x768@60.00Hz",
    position = "-1366x0",
    scale    = 1,
})

---------------------
---- MY PROGRAMS ----
---------------------

local terminal    = "ghostty"
local fileManager = "nemo"
-- The launcher, symbol picker, power menu and clipboard history are the shell's
-- keyboard menus. Each but the last, which the shell alone keeps, falls back to
-- its wofi version when the shell is not running.
local menu        = "qs ipc call shell menu launcher || wofi --show drun"
local sym         = "qs ipc call shell menu symbols || /home/marchall/documents/sym/symbol-picker.sh"
local power       = "qs ipc call shell menu power || /home/marchall/documents/small-scripts/power"
local clipboard   = "qs ipc call shell menu clipboard"

-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
    hl.exec_cmd("/home/marchall/.config/workbench/session-start")
    hl.exec_cmd("/home/marchall/.config/workbench/taildrop-session-start")
    -- The bar is the Quickshell config in ~/.config/quickshell, which runs its
    -- own workspace watcher. For the old top bar instead, start `waybar` and
    -- `~/.config/waybar/scripts/workspace-watch.py` here.
    hl.exec_cmd("qs & hyprpaper & hyprsunset")
    hl.exec_cmd("hypridle")
end)

-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

hl.env("XCURSOR_THEME", "Bibata-Modern-Ice")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")

-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
    general = {
        gaps_in  = 5,
        gaps_out = 10,

        border_size = 2,

        col = {
            active_border   = { colors = { "rgba(f07828ee)" }, angle = 45 },
            inactive_border = "rgba(3d5058aa)",
        },

        resize_on_border = false,
        allow_tearing    = false,
        layout           = "dwindle",
    },

    decoration = {
        rounding       = 10,
        rounding_power = 2,

        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = "rgba(1a1a1aee)",
        },

        blur = {
            enabled  = true,
            size     = 3,
            passes   = 1,
            vibrancy = 0.1696,
        },
    },

    animations = {
        enabled = true,
    },
})

hl.curve("easeOutQuint",   { type = "bezier", points = { { 0.23, 1 },    { 0.32, 1 }    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 }    } })
hl.curve("linear",         { type = "bezier", points = { { 0, 0 },       { 1, 1 }       } })
hl.curve("almostLinear",   { type = "bezier", points = { { 0.5, 0.5 },   { 0.75, 1.0 }  } })
hl.curve("quick",          { type = "bezier", points = { { 0.15, 0 },    { 0.1, 1 }     } })

hl.animation({ leaf = "global",        enabled = true, speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true, speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true, speed = 4.79, bezier = "easeOutQuint" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 4.1,  bezier = "easeOutQuint",   style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 1.49, bezier = "linear",         style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true, speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true, speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 4,    bezier = "easeOutQuint",   style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 1.5,  bezier = "linear",         style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.39, bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 1.94, bezier = "almostLinear",   style = "fade" })
hl.animation({ leaf = "workspacesIn",  enabled = true, speed = 1.21, bezier = "almostLinear",   style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 1.94, bezier = "almostLinear",   style = "fade" })

hl.config({
    dwindle = {
        preserve_split = true,
    },

    group = {
        groupbar = {
            enabled = false,
        },
    },

    master = {
        new_status = "master",
    },

    misc = {
        force_default_wallpaper  = 0,
        disable_hyprland_logo    = false,
        disable_splash_rendering = true,
        focus_on_activate        = true,
    },
})

---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout  = "us,ru",
        kb_variant = "",
        kb_model   = "",
        kb_options = "grp:alt_space_toggle",
        kb_rules   = "",

        follow_mouse = 1,
        sensitivity  = 0,

        touchpad = {
            natural_scroll = false,
        },
    },
})

hl.device({
    name        = "epic-mouse-v1",
    sensitivity = -0.5,
})

---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER"

-- Keep each workspace's dwindle tree alive while presenting its windows in
-- Hyprland's native monocle layout. Unlike the old address-based group script,
-- this always decides from the workspace's live layout, so the first toggle is
-- never consumed by stale window state.
local stateHome = os.getenv("XDG_STATE_HOME")
if not stateHome or stateHome == "" then
    stateHome = (os.getenv("HOME") or "/home/marchall") .. "/.local/state"
end

local workspaceLayoutStateDir = stateHome .. "/hypr"
local workspaceLayoutStateFile = workspaceLayoutStateDir .. "/workspace-layouts.lua"
local workspaceLayouts = {}
workbench = workbench or {}

do
    local stateChunk = loadfile(workspaceLayoutStateFile, "t", {})
    if stateChunk then
        local loaded, savedLayouts = pcall(stateChunk)
        if loaded and type(savedLayouts) == "table" then
            workspaceLayouts = savedLayouts
        end
    end
end

for _, savedLayout in pairs(workspaceLayouts) do
    if type(savedLayout) == "table"
        and type(savedLayout.workspace) == "string"
        and type(savedLayout.layout) == "string" then
        -- Hyprland 0.57 rejects "name:<number>" selectors, so older state
        -- entries for numbered workspaces must use the bare ID instead.
        local numericId = savedLayout.workspace:match("^name:(%d+)$")
        if numericId then
            savedLayout.workspace = numericId
        end
        hl.workspace_rule({
            workspace = savedLayout.workspace,
            layout = savedLayout.layout,
        })
    end
end

local function activeWorkspace()
    return hl.get_active_special_workspace() or hl.get_active_workspace()
end

local function workspaceSelector(workspace)
    if workspace.special then
        return tostring(workspace.name)
    end
    -- Numbered workspaces must be selected by ID: the workspace filter treats
    -- "name:3" as an error and the rule would silently never match.
    local id = tonumber(workspace.id)
    if id and id > 0 then
        return tostring(math.tointeger(id) or id)
    end
    return "name:" .. tostring(workspace.name)
end

-- hl.workspace_rule() does not re-evaluate layouts of existing workspaces at
-- runtime. Re-setting general.layout schedules the layout refresh that does.
local function refreshWorkspaceLayouts()
    local defaultLayout = hl.get_config("general.layout")
    if type(defaultLayout) ~= "string" or defaultLayout == "" then
        defaultLayout = "dwindle"
    end
    hl.config({ general = { layout = defaultLayout } })
end

local function workspaceKey(workspace)
    return tostring(workspace.id) .. ":" .. tostring(workspace.name)
end

local function persistWorkspaceLayouts()
    os.execute("mkdir -p -- " .. string.format("%q", workspaceLayoutStateDir))

    local temporaryFile = workspaceLayoutStateFile .. ".tmp"
    local stateFile, openError = io.open(temporaryFile, "w")
    if not stateFile then
        print("Could not persist workspace layouts: " .. tostring(openError))
        return
    end

    stateFile:write("return {\n")
    for key, savedLayout in pairs(workspaceLayouts) do
        stateFile:write(string.format(
            "    [%q] = { workspace = %q, layout = %q, pre_stack_layout = %q },\n",
            key,
            savedLayout.workspace,
            savedLayout.layout,
            savedLayout.pre_stack_layout or ""
        ))
    end
    stateFile:write("}\n")
    stateFile:close()

    local renamed, renameError = os.rename(temporaryFile, workspaceLayoutStateFile)
    if not renamed then
        print("Could not install workspace layout state: " .. tostring(renameError))
    end
end

function workbench.toggleWorkspaceStack()
    local workspace = activeWorkspace()
    if not workspace then
        return
    end

    local key = workspaceKey(workspace)
    local selector = workspaceSelector(workspace)
    local nextLayout
    local preStackLayout

    if workspace.tiled_layout == "monocle" then
        local savedLayout = workspaceLayouts[key]
        nextLayout = savedLayout and savedLayout.pre_stack_layout or "dwindle"
        if not nextLayout or nextLayout == "" then
            nextLayout = "dwindle"
        end
    else
        preStackLayout = workspace.tiled_layout
        nextLayout = "monocle"
    end

    workspaceLayouts[key] = {
        workspace = selector,
        layout = nextLayout,
        pre_stack_layout = preStackLayout,
    }
    persistWorkspaceLayouts()

    hl.workspace_rule({
        workspace = selector,
        layout = nextLayout,
    })
    refreshWorkspaceLayouts()
    hl.exec_cmd("qs ipc call workspaces refresh; pkill -RTMIN+9 waybar")
end

-- Whether a workspace has tiled windows that are not in a group.
local function tiledOutside(workspace, group)
    for _, window in ipairs(hl.get_workspace_windows(workspace)) do
        if not window.floating and window.group ~= group then
            return true
        end
    end
    return false
end

-- Up and down go through what is stacked where the focus is: a stacked
-- workspace's windows, or a group's. A stack may hold a group, which it counts
-- as one window; a group that is all it holds would leave it nothing to go
-- through. So a group's windows come first, and past its last the group is
-- wound back to its other end and the stack goes on to its next window.
function workbench.cycleStackOrGroup(direction)
    local forward = direction == "next"
    local workspace = activeWorkspace()
    local stacked = workspace and workspace.tiled_layout == "monocle"
    local window = hl.get_active_window()
    local group = window and window.group
    local grouped = group ~= nil and group.size > 1

    -- At the group's last window, with more of the stack beyond it.
    local leaving = grouped and stacked
        and group.current_index == (forward and group.size or 1)
        and tiledOutside(workspace, group)

    if not stacked or grouped then
        hl.dispatch(forward and hl.dsp.group.next() or hl.dsp.group.prev())
    end
    if stacked and (not grouped or leaving) then
        hl.dispatch(hl.dsp.layout(forward and "cyclenext" or "cycleprev"))
    end
end

hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + SHIFT + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ action = "toggle" }))
hl.bind(mainMod .. " + Q", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + I", hl.dsp.exec_cmd("flameshot gui"))
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + O", hl.dsp.exec_cmd(sym))
-- P was pseudotiling, not wanted for now: hl.dsp.window.pseudo()
hl.bind(mainMod .. " + P", hl.dsp.exec_cmd(clipboard))
hl.bind(mainMod .. " + Z", hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + T", hl.dsp.group.toggle())
hl.bind(mainMod .. " + space", workbench.toggleWorkspaceStack)
hl.bind(mainMod .. " + U", hl.dsp.exec_cmd(power))
hl.bind(mainMod .. " + F3", hl.dsp.exec_cmd("pavucontrol -t 3"))

-- Move focus with mainMod + vim keys.
hl.bind(mainMod .. " + l", hl.dsp.focus({ direction = "l" }))
hl.bind(mainMod .. " + h", hl.dsp.focus({ direction = "r" }))
hl.bind(mainMod .. " + k", hl.dsp.focus({ direction = "u" }))
hl.bind(mainMod .. " + j", hl.dsp.focus({ direction = "d" }))
hl.bind(mainMod .. " + up", function()
    workbench.cycleStackOrGroup("next")
end)
hl.bind(mainMod .. " + SHIFT + t", hl.dsp.window.move({ out_of_group = true }))
hl.bind(mainMod .. " + down", function()
    workbench.cycleStackOrGroup("previous")
end)
hl.bind(mainMod .. " + SHIFT + k", hl.dsp.window.move({ direction = "u" }))
hl.bind(mainMod .. " + SHIFT + j", hl.dsp.window.move({ direction = "d" }))
hl.bind(mainMod .. " + SHIFT + h", hl.dsp.window.move({ direction = "l" }))
hl.bind(mainMod .. " + SHIFT + l", hl.dsp.window.move({ direction = "r" }))

hl.bind(mainMod .. " + SHIFT + n", hl.dsp.workspace.move({ monitor = "-1" }))
hl.bind(mainMod .. " + SHIFT + m", hl.dsp.workspace.move({ monitor = "+1" }))

local workspaceKeys = {
    { "1", 1 },
    { "2", 2 },
    { "3", 3 },
    { "4", 4 },
    { "5", 5 },
    { "6", 6 },
    { "7", 7 },
    { "8", 8 },
    { "9", 9 },
    { "0", 10 },
    { "F1", 11 },
    { "F2", 12 },
    { "F3", 13 },
    { "F4", 14 },
    { "F5", 15 },
    { "F6", 16 },
    { "F7", 17 },
    { "F8", 18 },
    { "F9", 19 },
    { "F10", 20 },
}

for _, workspaceKey in ipairs(workspaceKeys) do
    local key, workspace = workspaceKey[1], workspaceKey[2]
    hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = workspace }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = workspace }))
end

hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))
hl.bind(mainMod .. " + C", hl.dsp.workspace.toggle_special("calc"))

hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true, repeating = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true })

hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

-- Converted from ~/.config/hypremoji/hypremoji.conf.
hl.bind(mainMod .. " + period", hl.dsp.exec_cmd("hypremoji"))

--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

hl.window_rule({
    name  = "pavucontrol-float",
    match = { class = "^(org.pulseaudio.pavucontrol)$" },
    float = true,
    size  = { 1200, 600 },
})

hl.window_rule({
    name  = "blueberry-float",
    match = { class = "^(blueberry.py)$" },
    float = true,
    size  = { 700, 800 },
})

-- The calculator lives on a special workspace of its own. SUPER + C slides it
-- into the bottom-right corner and back out; it is only hidden, never closed,
-- so what was worked out is still there. The first press starts it.
hl.workspace_rule({
    workspace        = "special:calc",
    on_created_empty = "gnome-calculator",
    animation        = "slidefade 25%",
})

hl.window_rule({
    name      = "calc-float",
    match     = { class = "^(org.gnome.Calculator)$" },
    float     = true,
    size      = { 700, 800 },
    -- Clear of the screen frame (8) and the outer gap (10).
    move      = { "monitor_w-window_w-18", "monitor_h-window_h-18" },
    workspace = "special:calc",
})

hl.window_rule({
    name  = "mpv-float",
    match = { class = "^(mpv)$" },
    float = true,
    -- No size here: mpv picks one that matches the video (autofit in
    -- mpv.conf), and resizing by mouse keeps that shape.
    center            = true,
    keep_aspect_ratio = true,
})

hl.window_rule({
    name  = "matplotlib-float",
    match = { class = "^(Matplotlib)$" },
    float = true,
    size  = { 1200, 800 },
})

hl.window_rule({
    name  = "feh-float",
    match = { class = "^(feh)$" },
    float = true,
    size  = { 1200, 800 },
})

hl.window_rule({
    name  = "flameshot-isolate-from-groups",
    match = { class = "^(flameshot)$" },
    float = true,
    group = "deny",
})

hl.window_rule({
    name  = "flameshot-pin-float",
    match = {
        class = "^(flameshot)$",
        title = "^(flameshot-pin)$",
    },
    float = true,
    size  = { 1200, 800 },
})

hl.window_rule({
    name  = "hypremoji-float",
    match = { title = "^(HyprEmoji)$" },
    float = true,
})

hl.window_rule({
    name  = "hypremoji-position",
    match = { title = "^(HyprEmoji)$" },
    move  = { "cursor_x-(window_w*0.5)", "cursor_y-(window_h*0.05)" },
})

hl.window_rule({
    name  = "hypremoji-size",
    match = { title = "^(HyprEmoji)$" },
    size  = { 307, 340 },
})

hl.window_rule({
    name  = "nmtui-float",
    match = {
        class = "^(org.marchall.nmtui)$",
        title = "^(nmtui)$",
    },
    float = true,
    size  = { 900, 650 },
})

hl.window_rule({
    name  = "systui-float",
    match = {
        class = "^(org.marchall.systui)$",
        title = "^(systui)$",
    },
    float = true,
    size  = { "1600", "900" },
	center = true,
})

hl.window_rule({
    name  = "steam-friends-float",
    match = {
        class = "^(steam)$",
        title = "^(Friends List)$",
    },
    float = true,
    size  = { 430, 760 },
})

hl.window_rule({
    name  = "steam-messages-float",
    match = {
        class = "^(steam)$",
        title = ".*(Chat|Message|Messages).*",
    },
    float = true,
    size  = { 720, 620 },
})

-- Ignore maximize requests from apps.
-- hl.window_rule({
--     name = "suppress-maximize-events",
--     match = { class = ".*" },
--     suppress_event = "maximize",
-- })

-- Fix some dragging issues with XWayland.
-- hl.window_rule({
--     name = "fix-xwayland-drags",
--     match = {
--         class = "^$",
--         title = "^$",
--         xwayland = true,
--         float = true,
--         fullscreen = false,
--         pin = false,
--     },
--     no_focus = true,
-- })

hl.layer_rule({
    name = "waybar-blur",
    match = { namespace = "^waybar$" },
    blur = true,
    ignore_alpha = 0.5,
})

-- The shell is one full-screen layer; blur only where it draws its surface.
hl.layer_rule({
    name = "workbench-shell-blur",
    match = { namespace = "^workbench-shell$" },
    blur = true,
    ignore_alpha = 0.5,
})

-- The shell's keyboard menus dim the whole screen; blur only behind the card.
hl.layer_rule({
    name = "workbench-menu-blur",
    match = { namespace = "^workbench-menu$" },
    blur = true,
    ignore_alpha = 0.5,
})
