-- Quorzant Linux - sesion Hyprland (Hyprland 0.57+, configuracion en Lua).
-- Mosaico con huecos, esquinas "squircle", vidrio con blur y animaciones con resorte.
-- Es la config de sistema; para personalizar, copiala a ~/.config/hypr/hyprland.lua
-- y usa la sesion "Hyprland" (que lee ese archivo).
--
-- Cada seccion va dentro de safe(): un error en una parte no dispara el modo de emergencia.

local function safe(name, fn)
    local ok, err = pcall(fn)
    if not ok then
        pcall(function()
            hl.exec_cmd("sh -c 'echo \"quorzant: " .. name .. ": " .. tostring(err):gsub("[\"'`$\\]", "") .. "\" >> /tmp/quorzant-hypr-errors.log'")
        end)
    end
end

local wallpaper = "/usr/share/backgrounds/quorzant-aurora.png"
local quorzant  = "/usr/share/quorzant"
local terminal  = "/usr/libexec/quorzant-terminal"
local widget    = "foot -c " .. quorzant .. "/foot/foot.ini"

------------------
---- MONITORES ----
------------------
safe("monitor", function()
    -- Escala 1 por defecto: "auto" elegia 2x en pantallas virtuales y dejaba todo gigante.
    -- En pantallas 4K / HiDPI se cambia en ~/.config/quorzant/user.lua (ver mas abajo).
    hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
end)

---------------------
---- ENTORNO / ENV ----
---------------------
safe("env", function()
    hl.env("XCURSOR_SIZE", "24")
    hl.env("HYPRCURSOR_SIZE", "24")
    -- Apps Qt (Dolphin, Ajustes) con el tema oscuro de KDE; GTK lo toma de /etc/gtk-*/settings.ini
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
            gaps_in     = 6,
            gaps_out    = 12,
            border_size = 2,
            col = {
                active_border   = "rgba(8B5CF6ee)",
                inactive_border = "rgba(27223Baa)",
            },
            resize_on_border = true,
            layout = "dwindle",
        },

        decoration = {
            rounding       = 14,
            rounding_power = 3.5, -- >2 da esquinas "squircle" (curva continua)
            active_opacity   = 0.94,
            inactive_opacity = 0.88,

            shadow = {
                enabled      = true,
                range        = 32,
                render_power = 3,
                color        = 0x66000000,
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

        dwindle = { preserve_split = true },

        misc = {
            force_default_wallpaper = 0,
            disable_hyprland_logo   = true,
        },

        input = {
            kb_layout    = "latam",
            follow_mouse = 1,
            touchpad = { natural_scroll = true },
        },
    })
end)

--------------------------------------------------------------
---- ANIMACIONES: resortes con ligero rebote (estilo Apple) ----
--------------------------------------------------------------
-- Resorte: masa 1, rigidez 200, amortiguacion 22 (~0.78 de amortiguacion critica).
safe("curvas", function()
    hl.curve("qzSpring", { type = "spring", mass = 1, stiffness = 200, damping = 22 })
    hl.curve("qzSoft",   { type = "spring", mass = 1, stiffness = 150, damping = 24 })
    hl.curve("qzOut",    { type = "bezier", points = { {0.16, 1}, {0.3, 1} } })
    hl.curve("qzFade",   { type = "bezier", points = { {0.4, 0}, {0.2, 1} } })
    hl.curve("qzSnap",   { type = "bezier", points = { {0.2, 0.9}, {0.3, 1} } }) -- rapida: abrir, minimizar y acoplar
end)

safe("animaciones", function()
    hl.animation({ leaf = "global",        enabled = true, speed = 10,  bezier = "default" })
    hl.animation({ leaf = "windows",       enabled = true, speed = 1.8, bezier = "qzSnap" })
    hl.animation({ leaf = "windowsIn",     enabled = true, speed = 1.8, bezier = "qzSnap",   style = "popin 90%" })
    hl.animation({ leaf = "windowsOut",    enabled = true, speed = 1.8, bezier = "qzSnap",   style = "popin 90%" })
    hl.animation({ leaf = "windowsMove",   enabled = true, speed = 1.8, bezier = "qzSnap" })
    hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 1.8, bezier = "qzSnap", style = "slidefadevert 20%" })
    hl.animation({ leaf = "fadeIn",        enabled = true, speed = 3.0, bezier = "qzFade" })
    hl.animation({ leaf = "fadeOut",       enabled = true, speed = 2.6, bezier = "qzFade" })
    hl.animation({ leaf = "fade",          enabled = true, speed = 3.0, bezier = "qzFade" })
    hl.animation({ leaf = "border",        enabled = true, speed = 5,   bezier = "qzOut" })
    hl.animation({ leaf = "layers",        enabled = true, speed = 4,   bezier = "qzOut" })
    hl.animation({ leaf = "layersIn",      enabled = true, speed = 4.2, spring = "qzSoft",   style = "slide" })
    hl.animation({ leaf = "layersOut",     enabled = true, speed = 3,   bezier = "qzOut",    style = "slide" })
    hl.animation({ leaf = "workspaces",    enabled = true, speed = 4.4, spring = "qzSoft",   style = "slide" })
    hl.animation({ leaf = "workspacesIn",  enabled = true, speed = 4.4, spring = "qzSoft",   style = "slide" })
    hl.animation({ leaf = "workspacesOut", enabled = true, speed = 4.4, spring = "qzSoft",   style = "slide" })
end)

--------------------------------------------------------------
---- BARRA DE TITULO con botones minimizar / maximizar / cerrar ----
--------------------------------------------------------------
-- Plugin hyprbars (paquete hyprland-plugins). Titulo a la izquierda y botones a la derecha,
-- como en Windows. Los botones se listan de derecha a izquierda: cerrar, maximizar, minimizar.
-- "Minimizar" manda la ventana al escritorio especial "minimized" (Super+Z lo muestra o oculta).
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
                bar_height                = 32,
                bar_color                 = "rgba(13111ccc)",
                bar_blur                  = true,
                col                       = { text = "rgba(f3f4f6ff)" },
                bar_text_font             = "JetBrains Mono",
                bar_text_size             = 11,
                bar_text_align            = "left",
                bar_buttons_alignment     = "right",
                bar_part_of_window        = true,
                bar_precedence_over_border = true,
                bar_padding               = 14,
                bar_button_padding        = 8,
                on_double_click = "/usr/libexec/quorzant-win max",
            },
        },
    })

    hl.plugin.hyprbars.add_button({
        bg_color = "rgba(ef4444cc)", fg_color = "rgb(ffffff)", size = 20, icon = "✕",
        action = "/usr/libexec/quorzant-win close",
    })
    hl.plugin.hyprbars.add_button({
        bg_color = "rgba(27223bff)", fg_color = "rgb(f3f4f6)", size = 20, icon = "▢",
        action = "/usr/libexec/quorzant-win max",
    })
    hl.plugin.hyprbars.add_button({
        bg_color = "rgba(27223bff)", fg_color = "rgb(f3f4f6)", size = 20, icon = "—",
        action = "/usr/libexec/quorzant-win min",
    })
end)

---------------------------------
---- CAPAS: vidrio para la barra ----
---------------------------------
-- Borde con degradado violeta (si esta version no acepta la forma de tabla, queda el color solido de arriba)
safe("bordes", function()
    local ok = pcall(hl.config, { general = { col = { active_border = { colors = { "rgba(8B5CF6ee)", "rgba(A855F7ee)" }, angle = 45 } } } })
    if not ok then pcall(hl.config, { general = { col = { active_border = "rgba(8B5CF6ee) rgba(A855F7ee) 45deg" } } }) end
end)

safe("capas", function()
    hl.layer_rule({ name = "qz-waybar-glass", match = { namespace = "^waybar$" }, blur = true, ignore_alpha = 0.2 })
    hl.layer_rule({ name = "qz-dock-glass",   match = { namespace = "^qz-dock$" }, blur = true, ignore_alpha = 0.2 })
    hl.layer_rule({ name = "qz-island-glass", match = { namespace = "^qz-island$" }, blur = true, ignore_alpha = 0.2 })
    hl.layer_rule({ name = "qz-menu-glass",   match = { namespace = "^qz-startmenu$" }, blur = true, ignore_alpha = 0.2 })
    hl.layer_rule({ name = "qz-snap-glass",   match = { namespace = "^qz-snap$" }, blur = true, ignore_alpha = 0.2 })
    hl.layer_rule({ name = "qz-rofi-glass",  match = { namespace = "^rofi$" }, blur = true, ignore_alpha = 0.2 })
end)

-- Todas las ventanas: flotantes, centradas y de tamano comodo (estilo escritorio tradicional).
-- Las reglas de abajo (widgets, apps propias) las pisan.
safe("reglas globales", function()
    hl.window_rule({ name = "qz-float-all", match = { class = ".*" }, float = true, center = true, size = "(monitor_w*0.75) (monitor_h*0.78)" })
end)

-- Juegos y video: sin transparencia para no perder nitidez ni rendimiento
safe("opacos", function()
    hl.window_rule({ name = "qz-opaque-fs",    match = { fullscreen = true }, opaque = true })
    hl.window_rule({ name = "qz-opaque-games", match = { class = "^(steam_app_.*|gamescope|mpv|vlc)$" }, opaque = true })
end)

-- Apps propias (Libadwaita): ocultan sus botones de ventana para no duplicar los de hyprbars;
-- aca solo se les da un tamano comodo.
safe("apps propias", function()
    hl.window_rule({ name = "qz-apps-size", match = { class = "^org[.]quorzant[.]" }, size = "940 640" })
end)

-- Minimizar desde el boton nativo de GTK/Libadwaita: manda la ventana al escritorio especial
safe("minimizar", function()
    hl.on("window.minimize", function() hl.exec_cmd("/usr/libexec/quorzant-win min") end)
end)

safe("reglas", function()
    -- Widgets: ventanas flotantes en posiciones fijas, sin robar el foco ni tapar el trabajo
    hl.window_rule({ name = "qz-w-fetch",  match = { class = "^qz-fetch$" },  float = true, no_initial_focus = true, size = "440 300", move = "24 64" })
end)

---------------------------------------
---- ARRANQUE: fondo, barra, widgets ----
---------------------------------------
safe("arranque", function()
    hl.on("hyprland.start", function()
        hl.exec_cmd("/usr/libexec/quorzant-apply-theme")
        hl.exec_cmd("swaybg -i " .. wallpaper .. " -m fill")
        hl.exec_cmd("waybar -c " .. quorzant .. "/waybar/config.jsonc -s " .. quorzant .. "/waybar/style.css")
        -- Centro de notificaciones (swaync) y UN solo proceso de Quickshell: dock, isla y menu de inicio
        hl.exec_cmd("sh -c 'command -v swaync >/dev/null 2>&1 && exec swaync -c " .. quorzant .. "/swaync/config.json -s " .. quorzant .. "/swaync/style.css'")
        hl.exec_cmd("sh -c 'command -v quickshell >/dev/null 2>&1 && exec env QT_QUICK_BACKEND=software quickshell -p " .. quorzant .. "/shell/shell.qml'")
        -- Bloqueo por inactividad y agente de permisos
        hl.exec_cmd("sh -c 'command -v hypridle >/dev/null 2>&1 && exec hypridle -c " .. quorzant .. "/hypr/hypridle.conf'")
        hl.exec_cmd("sh -c '[ -x /usr/libexec/hyprpolkitagent ] && exec /usr/libexec/hyprpolkitagent'")
        -- Esenciales de sistema: red, bluetooth, discos USB, portapapeles
        hl.exec_cmd("sh -c 'command -v nm-applet >/dev/null 2>&1 && exec nm-applet --indicator'")
        hl.exec_cmd("sh -c 'command -v blueman-applet >/dev/null 2>&1 && exec blueman-applet'")
        hl.exec_cmd("sh -c 'command -v udiskie >/dev/null 2>&1 && exec udiskie --tray'")
        hl.exec_cmd("sh -c 'command -v cliphist >/dev/null 2>&1 && exec wl-paste --watch cliphist store'")
        -- Terminal con fastfetch (unico "widget" del escritorio)
        hl.exec_cmd(widget .. " -a qz-fetch sh -c \"fastfetch -c " .. quorzant .. "/fastfetch/config.jsonc; exec sleep infinity\"")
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

bind(mod .. " + RETURN",        function() return hl.dsp.exec_cmd(terminal) end)
-- Toque corto de la tecla Super: menu de inicio (al soltarla)
bind("SUPER_L",                 function() return hl.dsp.exec_cmd("/usr/libexec/quorzant-startmenu") end, { release = true })
bind(mod .. " + D",             function() return hl.dsp.exec_cmd("/usr/libexec/quorzant-startmenu") end)
bind(mod .. " + E",             function() return hl.dsp.exec_cmd("dolphin") end)
bind(mod .. " + Q",             function() return hl.dsp.window.close() end)
bind("ALT + F4",                function() return hl.dsp.window.close() end)
bind(mod .. " + F",             function() return hl.dsp.window.fullscreen() end)
bind(mod .. " + V",             function() return hl.dsp.window.float({ action = "toggle" }) end)
bind(mod .. " + J",             function() return hl.dsp.layout("togglesplit") end)
bind(mod .. " + L",             function() return hl.dsp.exec_cmd("hyprlock -c " .. quorzant .. "/hypr/hyprlock.conf") end)
bind(mod .. " + Z",             function() return hl.dsp.exec_cmd("/usr/libexec/quorzant-win menu") end)
bind(mod .. " + SHIFT + Z",     function() return hl.dsp.workspace.toggle_special("minimized") end)
bind(mod .. " + SHIFT + E",     function() return hl.dsp.exit() end)
bind(mod .. " + M",             function() return hl.dsp.exit() end)
bind("CTRL + SHIFT + ESCAPE",   function() return hl.dsp.exec_cmd("quorzant-tasks") end)
bind(mod .. " + SHIFT + S",     function() return hl.dsp.exec_cmd("sh -c 'grim -g \"$(slurp)\" - | wl-copy'") end)
bind("PRINT",                   function() return hl.dsp.exec_cmd("sh -c 'grim -g \"$(slurp)\" - | wl-copy'") end)
-- Captura con editor, historial del portapapeles, menu de apagado
bind(mod .. " + SHIFT + A",     function() return hl.dsp.exec_cmd("sh -c 'grim -g \"$(slurp)\" - | swappy -f -'") end)
bind(mod .. " + C",             function() return hl.dsp.exec_cmd("sh -c 'cliphist list | rofi -dmenu -i -p Portapapeles -theme " .. quorzant .. "/rofi/list.rasi | cliphist decode | wl-copy'") end)
bind(mod .. " + X",             function() return hl.dsp.exec_cmd("rofi -show Energia -modi \"Energia:/usr/libexec/quorzant-rofi-power\" -theme " .. quorzant .. "/rofi/list.rasi") end)
bind(mod .. " + I",             function() return hl.dsp.exec_cmd("quorzant-settings") end)
bind(mod .. " + N",             function() return hl.dsp.exec_cmd("swaync-client -t -sw") end)
bind(mod .. " + F1",            function() return hl.dsp.exec_cmd("sh -c 'rofi -dmenu -i -p Atajos -theme " .. quorzant .. "/rofi/list.rasi < " .. quorzant .. "/atajos.txt'") end)

bind(mod .. " + left",  function() return hl.dsp.exec_cmd("/usr/libexec/quorzant-win snap-left") end)
bind(mod .. " + right", function() return hl.dsp.exec_cmd("/usr/libexec/quorzant-win snap-right") end)
bind(mod .. " + up",    function() return hl.dsp.exec_cmd("/usr/libexec/quorzant-win max") end)
bind(mod .. " + down",  function() return hl.dsp.exec_cmd("/usr/libexec/quorzant-win center") end)
bind("ALT + TAB",               function() return hl.dsp.window.cycle_next() end)

for i = 1, 5 do
    bind(mod .. " + " .. i,            function() return hl.dsp.focus({ workspace = i }) end)
    bind(mod .. " + SHIFT + " .. i,    function() return hl.dsp.window.move({ workspace = i }) end)
end

bind(mod .. " + mouse:272", function() return hl.dsp.window.drag() end,   { mouse = true })
bind(mod .. " + mouse:273", function() return hl.dsp.window.resize() end, { mouse = true })

bind("XF86AudioRaiseVolume", function() return hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+") end, { locked = true, repeating = true })
bind("XF86AudioLowerVolume", function() return hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-") end,      { locked = true, repeating = true })
bind("XF86AudioMute",        function() return hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle") end,     { locked = true })
bind("XF86MonBrightnessUp",  function() return hl.dsp.exec_cmd("brightnessctl set 5%+") end,                          { locked = true, repeating = true })
bind("XF86MonBrightnessDown",function() return hl.dsp.exec_cmd("brightnessctl set 5%-") end,                          { locked = true, repeating = true })

----------------------------------------------------------
---- AJUSTES DE USUARIO (opcional, no se pisan al actualizar) ----
----------------------------------------------------------
-- Copia /usr/share/quorzant/user.lua.example a ~/.config/quorzant/user.lua y editalo:
-- escala de pantalla, atajos propios, programas extra al iniciar, etc.
safe("usuario", function()
    local home = os.getenv("HOME")
    if home then
        local f = home .. "/.config/quorzant/user.lua"
        local fh = io.open(f, "r")
        if fh then fh:close(); dofile(f) end
    end
end)
