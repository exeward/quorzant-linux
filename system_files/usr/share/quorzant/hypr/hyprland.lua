-- Quorzant Linux - sesion Hyprland (Hyprland 0.57+, configuracion en Lua).
-- Diseno "Quorzant Violet": acento #9d6bff, paneles rgba(23,13,42,.66) con blur, radio 14.
-- Modo Windows por defecto (ventanas flotantes); Super+T alterna a mosaico.
-- Cada seccion va dentro de safe(): un error en una parte no dispara el modo de emergencia.

local function safe(name, fn)
    local ok, err = pcall(fn)
    if not ok then
        pcall(function()
            hl.exec_cmd("sh -c 'echo \"quorzant: " .. name .. ": " .. tostring(err):gsub("[\"'`$\\]", "") .. "\" >> /tmp/quorzant-hypr-errors.log'")
        end)
    end
end

local wallpaper = "/usr/share/backgrounds/quorzant-violet.jpg"
local quorzant  = "/usr/share/quorzant"
local terminal  = "/usr/libexec/quorzant-terminal"

------------------
---- MONITORES ----
------------------
safe("monitor", function()
    -- Escala 1 por defecto ("auto" elegia 2x en pantallas virtuales); en 4K se cambia en
    -- ~/.config/quorzant/user.lua (ver al final).
    hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
end)

---------------------
---- ENTORNO / ENV ----
---------------------
safe("env", function()
    hl.env("XCURSOR_SIZE", "24")
    hl.env("HYPRCURSOR_SIZE", "24")
    hl.env("QT_QPA_PLATFORMTHEME", "kde")
    hl.env("QT_STYLE_OVERRIDE", "kvantum")
    hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
    hl.env("HYPRCURSOR_THEME", "Bibata-Modern-Classic")
    hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
    hl.env("XDG_SESSION_TYPE", "wayland")
    -- En maquinas virtuales el GL no anda bien: apps GTK4 y Quickshell con renderizado por software
    local virt = os.execute("systemd-detect-virt --quiet")
    if virt == true or virt == 0 then
        hl.env("GSK_RENDERER", "cairo")
        hl.env("QT_QUICK_BACKEND", "software")
    end
end)

------------------------------------------
---- ASPECTO: huecos, bordes, vidrio ----
------------------------------------------
safe("config", function()
    hl.config({
        general = {
            gaps_in     = 5,
            gaps_out    = 12,
            border_size = 1,
            col = {
                active_border   = "rgba(9d6bffee)",
                inactive_border = "rgba(be96ff29)",
            },
            resize_on_border = true,
            layout = "dwindle",
        },

        decoration = {
            rounding         = 14,
            active_opacity   = 1.0,
            inactive_opacity = 0.94,

            shadow = {
                enabled      = true,
                range        = 14,
                render_power = 3,
                color        = 0x59000000,
            },

            blur = {
                enabled  = true,
                size     = 8,
                passes   = 3,
                new_optimizations = true,
                ignore_opacity    = false,
                noise    = 0.02,
                vibrancy = 0.2,
            },
        },

        animations = { enabled = true },
        dwindle    = { preserve_split = true },

        misc = {
            force_default_wallpaper = 0,
            disable_hyprland_logo   = true,
        },

        input = {
            kb_layout    = "latam",
            numlock_by_default = true,
            follow_mouse = 1,
            touchpad = { natural_scroll = true },
        },
    })
end)

-- Maquina virtual: sin desenfoque, sin sombras y sin animaciones. El GL virtual es lento y todo se siente trabado;
-- en un equipo real se mantiene el diseno completo.
safe("modo virtual", function()
    local virt = os.execute("systemd-detect-virt --quiet")
    if virt == true or virt == 0 then
        hl.config({
            decoration = { blur = { enabled = false }, shadow = { enabled = false } },
            animations = { enabled = false },
        })
    end
end)

-- Resplandor violeta en la ventana activa (si esta version no acepta la clave, queda la sombra neutra)
safe("sombra activa", function()
    hl.config({ decoration = { shadow = { color = 0x59000000, color_inactive = 0x40000000 } } })
end)

--------------------------------------------------------------
---- ANIMACIONES: cubic-bezier(.22,1,.36,1) como en la demo ----
--------------------------------------------------------------
safe("curvas", function()
    hl.curve("qzSoft", { type = "spring", mass = 1, stiffness = 150, damping = 24 })
    hl.curve("qzOut",  { type = "bezier", points = { {0.22, 1}, {0.36, 1} } }) -- curva de la demo
    hl.curve("qzFade", { type = "bezier", points = { {0.4, 0}, {0.2, 1} } })
    hl.curve("qzSnap", { type = "bezier", points = { {0.2, 0.9}, {0.3, 1} } })
end)

safe("animaciones", function()
    hl.animation({ leaf = "global",           enabled = true, speed = 10,  bezier = "default" })
    hl.animation({ leaf = "windows",          enabled = true, speed = 1.8, bezier = "qzSnap" })
    hl.animation({ leaf = "windowsIn",        enabled = true, speed = 1.8, bezier = "qzSnap", style = "popin 90%" })
    hl.animation({ leaf = "windowsOut",       enabled = true, speed = 1.8, bezier = "qzSnap", style = "popin 90%" })
    hl.animation({ leaf = "windowsMove",      enabled = true, speed = 1.8, bezier = "qzSnap" })
    -- minimizar: la ventana baja hacia el escritorio especial
    hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 1.8, bezier = "qzSnap", style = "slidefadevert 20%" })
    hl.animation({ leaf = "fadeIn",           enabled = true, speed = 3.0, bezier = "qzFade" })
    hl.animation({ leaf = "fadeOut",          enabled = true, speed = 2.6, bezier = "qzFade" })
    hl.animation({ leaf = "fade",             enabled = true, speed = 3.0, bezier = "qzFade" })
    hl.animation({ leaf = "border",           enabled = true, speed = 5,   bezier = "qzOut" })
    hl.animation({ leaf = "layers",           enabled = true, speed = 4,   bezier = "qzOut" })
    hl.animation({ leaf = "layersIn",         enabled = true, speed = 1.5, bezier = "qzOut", style = "fade" })
    hl.animation({ leaf = "layersOut",        enabled = true, speed = 1.5, bezier = "qzOut", style = "fade" })
    hl.animation({ leaf = "workspaces",       enabled = true, speed = 4.4, spring = "qzSoft", style = "slide" })
end)

--------------------------------------------------------------
---- BARRA DE TITULO con minimizar / maximizar / cerrar ----
--------------------------------------------------------------
-- Plugin hyprbars. Titulo a la izquierda (gris #9a9da6) y botones a la derecha. Limite del plugin:
-- los botones son circulos con un simbolo (la demo usa cuadrados redondeados con hover).
safe("hyprbars", function()
    local loaded = false
    for _, path in ipairs({
        "/usr/lib64/hyprland/libhyprbars.so",
        "/usr/lib/hyprland/libhyprbars.so",
        "/usr/lib64/hyprland/plugins/libhyprbars.so",
    }) do
        if pcall(hl.plugin.load, path) then loaded = true break end
    end
    if not loaded then error("libhyprbars.so no encontrado") end

    hl.config({
        plugin = {
            hyprbars = {
                bar_height                = 34,
                bar_color                 = "rgba(0f091ce6)",
                bar_blur                  = true,
                col                       = { text = "rgba(e8e9ecff)" },
                bar_text_font             = "Plus Jakarta Sans",
                bar_text_size             = 12,
                bar_text_align            = "left",
                bar_buttons_alignment     = "right",
                bar_part_of_window        = true,
                bar_precedence_over_border = true,
                bar_padding               = 14,
                bar_button_padding        = 6,
                on_double_click = "/usr/libexec/quorzant-win max",
            },
        },
    })

    hl.plugin.hyprbars.add_button({
        bg_color = "rgba(ffffff1a)", fg_color = "rgb(e8e9ec)", size = 26, icon = "✕",
        action = "/usr/libexec/quorzant-win close",
    })
    hl.plugin.hyprbars.add_button({
        bg_color = "rgba(ffffff1a)", fg_color = "rgb(e8e9ec)", size = 26, icon = "▢",
        action = "/usr/libexec/quorzant-win max",
    })
    hl.plugin.hyprbars.add_button({
        bg_color = "rgba(ffffff1a)", fg_color = "rgb(e8e9ec)", size = 26, icon = "—",
        action = "/usr/libexec/quorzant-win min",
    })
end)

---------------------------------
---- CAPAS: vidrio (blur) ----
---------------------------------
safe("capas", function()
    for _, ns in ipairs({ "waybar", "qz-dock", "qz-startmenu", "qz-control", "qz-osd", "qz-switcher", "qz-snap", "rofi",
                          "swaync-control-center", "swaync-notification-window" }) do
        hl.layer_rule({ name = "qz-glass-" .. ns, match = { namespace = "^" .. ns .. "$" }, blur = true, ignore_alpha = 0.3 })
    end
end)

----------------------------------------------------
---- VENTANAS: modo Windows (flotantes y centradas) ----
----------------------------------------------------
local flotar = nil
safe("reglas globales", function()
    flotar = hl.window_rule({ name = "qz-float-all", match = { class = ".*" }, float = true, center = true,
                              size = "(monitor_w*0.62) (monitor_h*0.72)" })
end)

-- Juegos y video: sin transparencia para no perder nitidez ni rendimiento
safe("opacos", function()
    hl.window_rule({ name = "qz-opaque-fs",    match = { fullscreen = true }, opaque = true })
    hl.window_rule({ name = "qz-opaque-games", match = { class = "^(steam_app_.*|gamescope|mpv|vlc)$" }, opaque = true })
end)

-- Apps propias (Libadwaita): tamano comodo (ocultan sus botones para no duplicar los de hyprbars)
safe("apps propias", function()
    hl.window_rule({ name = "qz-opaque-apps", match = { class = "^org[.]quorzant[.]" }, opaque = true })
    hl.window_rule({ name = "qz-apps-size", match = { class = "^org[.]quorzant[.]" }, size = "940 640" })
end)

-- Minimizar desde el boton nativo de GTK/Libadwaita: manda la ventana al escritorio especial
safe("minimizar", function()
    hl.on("window.minimize", function() hl.exec_cmd("/usr/libexec/quorzant-win min") end)
end)

---------------------------------------
---- ARRANQUE: fondo, barra, dock ----
---------------------------------------
safe("arranque", function()
    hl.on("hyprland.start", function()
        hl.exec_cmd("/usr/libexec/quorzant-apply-theme")
        hl.exec_cmd("swaybg -i " .. wallpaper .. " -m fill")
        hl.exec_cmd("waybar -c " .. quorzant .. "/waybar/config.jsonc -s " .. quorzant .. "/waybar/style.css")
        -- UN solo proceso de Quickshell: dock, menu de inicio, centro de control, isla (avisos incluidos)
        hl.exec_cmd("sh -c 'command -v quickshell >/dev/null 2>&1 && exec env QT_QUICK_BACKEND=software quickshell -p " .. quorzant .. "/shell/shell.qml'")
        -- Bloqueo por inactividad y agente de permisos
        hl.exec_cmd("sh -c 'command -v hypridle >/dev/null 2>&1 && exec hypridle -c " .. quorzant .. "/hypr/hypridle.conf'")
        hl.exec_cmd("sh -c '[ -x /usr/libexec/hyprpolkitagent ] && exec /usr/libexec/hyprpolkitagent'")
        -- Esenciales de sistema: red, bluetooth, discos USB, portapapeles
        hl.exec_cmd("sh -c 'command -v nm-applet >/dev/null 2>&1 && exec nm-applet --indicator'")
        hl.exec_cmd("sh -c 'command -v blueman-applet >/dev/null 2>&1 && exec blueman-applet'")
        hl.exec_cmd("sh -c 'command -v udiskie >/dev/null 2>&1 && exec udiskie --tray'")
        hl.exec_cmd("sh -c 'command -v cliphist >/dev/null 2>&1 && exec wl-paste --watch cliphist store'")
    end)
end)

----------------------------
---- ATAJOS (estilo Windows) ----
----------------------------
local mod = "SUPER"

local function bind(keys, dispatcher_fn, opts)
    safe("bind " .. keys, function()
        if opts then hl.bind(keys, dispatcher_fn(), opts) else hl.bind(keys, dispatcher_fn()) end
    end)
end
local function run(cmd) return function() return hl.dsp.exec_cmd(cmd) end end

-- Programas
bind(mod .. " + RETURN",        run(terminal))
bind("CTRL + ALT + T",          run(terminal))
bind(mod .. " + E",             run("dolphin"))
bind(mod .. " + B",             run("firefox"))
bind(mod .. " + I",             run("quorzant-settings"))
bind("CTRL + SHIFT + ESCAPE",   run("quorzant-tasks"))
-- Inicio: toque corto de la tecla Super (al soltarla) o Super + D
bind("SUPER_L",                 run("/usr/libexec/quorzant-startmenu"), { release = true })
bind(mod .. " + D",             run("/usr/libexec/quorzant-startmenu"))
-- Sistema
bind(mod .. " + L",             run("/usr/libexec/quorzant-lock"))
bind(mod .. " + N",             run("/usr/libexec/quorzant-island notes"))
bind(mod .. " + X",             run("rofi -show Energia -modi \"Energia:/usr/libexec/quorzant-rofi-power\" -theme " .. quorzant .. "/rofi/list.rasi"))
bind(mod .. " + V",             run("sh -c 'cliphist list | rofi -dmenu -i -p Portapapeles -theme " .. quorzant .. "/rofi/list.rasi | cliphist decode | wl-copy'"))
bind(mod .. " + SHIFT + S",     run("sh -c 'grim -g \"$(slurp)\" - | wl-copy'"))
bind("PRINT",                   run("sh -c 'grim -g \"$(slurp)\" - | wl-copy'"))
bind(mod .. " + SHIFT + A",     run("sh -c 'grim -g \"$(slurp)\" - | swappy -f -'"))
bind(mod .. " + F1",            run("sh -c 'rofi -dmenu -i -p Atajos -theme " .. quorzant .. "/rofi/list.rasi < " .. quorzant .. "/atajos.txt'"))
bind(mod .. " + SHIFT + E",     function() return hl.dsp.exit() end)
-- Ventanas
bind("ALT + F4",                function() return hl.dsp.window.close() end)
bind(mod .. " + Q",             function() return hl.dsp.window.close() end)
bind("ALT + TAB",               run("/usr/libexec/quorzant-switch next"))
bind("ALT_L",                   run("/usr/libexec/quorzant-switch commit"), { release = true })
-- al soltar Alt el modificador ALT todavia cuenta: sin esta variante el selector quedaba abierto
bind("ALT + ALT_L",             run("/usr/libexec/quorzant-switch commit"), { release = true, transparent = true })
bind("F11",                     function() return hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }) end)
bind(mod .. " + F",             function() return hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }) end)
bind(mod .. " + SHIFT + F",     function() return hl.dsp.window.float({ action = "toggle" }) end)
bind(mod .. " + left",          run("/usr/libexec/quorzant-win snap-left"))
bind(mod .. " + right",         run("/usr/libexec/quorzant-win snap-right"))
bind(mod .. " + up",            run("/usr/libexec/quorzant-win max"))
bind(mod .. " + down",          run("/usr/libexec/quorzant-win center"))
bind(mod .. " + Z",             run("/usr/libexec/quorzant-win menu"))
bind(mod .. " + SHIFT + Z",     function() return hl.dsp.workspace.toggle_special("minimized") end)
bind(mod .. " + J",             function() return hl.dsp.layout("togglesplit") end)
bind(mod .. " + G",             run("/usr/libexec/quorzant-gamemode toggle"))

-- Super+T: alterna modo Windows (flotantes) y mosaico
local mosaico = false
bind(mod .. " + T", function()
    return function()
        mosaico = not mosaico
        pcall(function() if flotar then flotar:set_enabled(not mosaico) end end)
        hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
    end
end)

for i = 1, 5 do
    bind(mod .. " + " .. i,            function() return hl.dsp.focus({ workspace = i }) end)
    bind(mod .. " + SHIFT + " .. i,    function() return hl.dsp.window.move({ workspace = i }) end)
end

bind(mod .. " + mouse:272", function() return hl.dsp.window.drag() end,   { mouse = true })
bind(mod .. " + mouse:273", function() return hl.dsp.window.resize() end, { mouse = true })

-- Teclas multimedia y brillo
bind("XF86AudioRaiseVolume", run("/usr/libexec/quorzant-osd vol-up"), { locked = true, repeating = true })
bind("XF86AudioLowerVolume", run("/usr/libexec/quorzant-osd vol-down"),      { locked = true, repeating = true })
bind("XF86AudioMute",        run("/usr/libexec/quorzant-osd mute"),     { locked = true })
bind("XF86AudioPlay",        run("playerctl play-pause"),                           { locked = true })
bind("XF86MonBrightnessUp",  run("/usr/libexec/quorzant-osd bri-up"),                          { locked = true, repeating = true })
bind("XF86MonBrightnessDown",run("/usr/libexec/quorzant-osd bri-down"),                          { locked = true, repeating = true })

----------------------------------------------------------
---- AJUSTES DE USUARIO (opcional, no se pisan al actualizar) ----
----------------------------------------------------------
-- Copia /usr/share/quorzant/user.lua.example a ~/.config/quorzant/user.lua y editalo.
safe("usuario", function()
    local home = os.getenv("HOME")
    if home then
        -- ajustes propios y Modo juego (quorzant-gamemode crea y borra gamemode.lua)
        for _, name in ipairs({ "user.lua", "gamemode.lua" }) do
            local f = home .. "/.config/quorzant/" .. name
            local fh = io.open(f, "r")
            if fh then fh:close(); dofile(f) end
        end
    end
end)
