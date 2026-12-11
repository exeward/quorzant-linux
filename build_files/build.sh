#!/bin/bash
# Quorzant Linux v0.4 (v0.3 + esenciales de sistema) - script de build compartido por ambas variantes.
# El escritorio de Quorzant es Hyprland; Plasma queda instalado solo como sesion de respaldo
# (sin personalizacion propia) hasta que se cambie la base a una imagen sin KDE.
set -ouex pipefail

# Copy the contents of system_files/ of the git repo to /
cp -avf "/ctx/system_files"/. /

### Kernel de la base (debe ser el esperado si se pidio verificarlo)
KERNEL_BASE="$(rpm -q --queryformat='%{VERSION}-%{RELEASE}.%{ARCH}' kernel-core)"
if [[ -n "${EXPECTED_KERNEL:-}" && "$KERNEL_BASE" != "$EXPECTED_KERNEL" ]]; then
    echo "ERROR: kernel de la base ($KERNEL_BASE) != esperado ($EXPECTED_KERNEL)" >&2
    exit 1
fi

### Marca: os-release y logo
set_osr() { # clave valor
    if grep -q "^$1=" /usr/lib/os-release; then
        sed -i "s|^$1=.*|$1=\"$2\"|" /usr/lib/os-release
    else
        echo "$1=\"$2\"" >> /usr/lib/os-release
    fi
}
set_osr NAME "Quorzant Linux"
set_osr PRETTY_NAME "Quorzant Linux"
sed -i '/^VARIANT=/d;/^VARIANT_ID=/d' /usr/lib/os-release
set_osr HOME_URL "https://github.com/exeward/quorzant-linux"
set_osr DOCUMENTATION_URL "https://github.com/exeward/quorzant-linux"
set_osr SUPPORT_URL "https://github.com/exeward/quorzant-linux/issues"
set_osr BUG_REPORT_URL "https://github.com/exeward/quorzant-linux/issues"
set_osr LOGO "quorzant-logo"
# ID/ID_LIKE se dejan como vienen (fedora) para no romper herramientas.

mkdir -p /usr/share/pixmaps
cp -f /usr/share/icons/hicolor/1024x1024/apps/quorzant-logo.png /usr/share/pixmaps/quorzant-logo.png
gtk-update-icon-cache -f /usr/share/icons/hicolor || true

### Escritorio de mosaico: Hyprland
# Hyprland NO esta en los repos oficiales de Fedora 45: viene del COPR de terceros pm4rcin/Hyprland
# (mantenido en https://github.com/LionHeartP/hyprlandRPM). Se activa solo durante el build.
dnf5 -y copr enable pm4rcin/Hyprland
dnf5 install -y hyprland waybar rofi swaybg foot cmatrix grim slurp wl-clipboard playerctl brightnessctl btop pavucontrol jetbrains-mono-fonts
dnf5 install -y hyprland-plugins hyprlock hypridle hyprpolkitagent
dnf5 install -y xdg-desktop-portal-hyprland hyprland-guiutils || true
dnf5 -y copr disable pm4rcin/Hyprland

### Isla dinamica (Quickshell, repos oficiales de Fedora)
dnf5 install -y quickshell

### Terminal, iconos y herramientas (repos oficiales de Fedora)
dnf5 install -y papirus-icon-theme fastfetch cava kitty

### Esenciales de un escritorio completo (repos oficiales de Fedora)
# red/bluetooth/USB en la bandeja, portapapeles, capturas con editor, visor de imagenes,
# reproductor, comprimidos, portal GTK (dialogos de abrir/guardar), temas GTK/Qt, menu de apagado
dnf5 install -y network-manager-applet blueman udiskie cliphist swappy wf-recorder wlogout \
    loupe mpv file-roller xdg-desktop-portal-gtk nm-connection-editor \
    qt6ct kvantum adw-gtk3-theme flatpak cups
# (perfiles de energia: ya lo da tuned-ppd, que trae la imagen)
systemctl enable cups.socket || true

### Gaming: MangoHud (HUD de FPS/uso), Gamescope (micro-compositor para juegos) y reglas udev de mandos (steam-devices).
# GameMode ya viene en la imagen base. Steam NO se instala: lo instala el usuario desde la Tienda (Flatpak).
dnf5 install -y mangohud gamescope steam-devices

### Servicios sobrantes en un PC de escritorio (todos reversibles con 'systemctl enable --now'):
#  - ModemManager: solo para modems moviles 3G/4G/5G; tarda ~8 s en arrancar y no se usa.
#  - avahi-daemon: anuncia el equipo en la red local (mDNS); filtra el nombre del equipo y no se usa (alineado con Escudos de privacidad).
#  - mdmonitor: vigila RAID por software (md); un PC de escritorio normal no lo tiene.
#  - fedora-atomic-desktop-appstream-cache-refresh: solo lo necesita Discover; la Tienda Quorzant usa el catalogo de Flathub.
#  - fedora-atomic-desktop-mandb-update: reindexa las paginas man tras cada actualizacion (puramente cosmetico).
# NO se tocan: firewalld, SELinux, auditd, updates (bootc/bootupd), sssd, tuned, mitigaciones de CPU.
systemctl disable ModemManager.service avahi-daemon.service avahi-daemon.socket mdmonitor.service     fedora-atomic-desktop-appstream-cache-refresh.service fedora-atomic-desktop-mandb-update.service || true

### Fuera lo que sobra (todo con || true: si un paquete no esta, no rompe el build)
dnf5 remove -y abrt abrt-desktop abrt-cli abrt-addon-ccpp abrt-addon-kerneloops abrt-addon-vmcore abrt-addon-xorg \
    kdeconnectd khelpcenter kmousetool kmouth kmag krfb plasma-welcome 2>/dev/null || true

### Starship: no esta en Fedora -> release oficial del autor, version fija y SHA256 verificado
STARSHIP_VERSION="v1.27.0"
STARSHIP_SHA256="3b94758850901717eb36aa1b53f8492c1322506ec6d41273bc6151e79ed8e4a1"
curl -fsSL -o /tmp/starship.tar.gz "https://github.com/starship/starship/releases/download/${STARSHIP_VERSION}/starship-x86_64-unknown-linux-gnu.tar.gz"
echo "${STARSHIP_SHA256}  /tmp/starship.tar.gz" | sha256sum -c -
tar -xzf /tmp/starship.tar.gz -C /usr/bin starship
chmod 0755 /usr/bin/starship

### Simbolos Nerd Font (iconos de Waybar): release oficial fijada y SHA256 verificado
NF_VERSION="v3.5.1"
NF_SHA256="01172f37db8543edb102e5cb5c64101c9f4686630804d49b419aa07b23a69996"
curl -fsSL -o /tmp/nf-symbols.tar.xz "https://github.com/ryanoasis/nerd-fonts/releases/download/${NF_VERSION}/NerdFontsSymbolsOnly.tar.xz"
echo "${NF_SHA256}  /tmp/nf-symbols.tar.xz" | sha256sum -c -
mkdir -p /usr/share/fonts/nerd-symbols
tar -xJf /tmp/nf-symbols.tar.xz -C /usr/share/fonts/nerd-symbols
fc-cache -f

### Tipografia del diseno: Plus Jakarta Sans (interfaz) + JetBrains Mono (RPM, datos y terminal) + Lucide (iconos de interfaz)
# Plus Jakarta Sans: OFL-1.1. Lucide: ISC. Releases oficiales con version fija y SHA256 verificado.
dnf5 install -y unzip
curl -fsSL -o /tmp/pjs.zip "https://github.com/tokotype/PlusJakartaSans/releases/download/2.7.1/PlusJakartaSans-2.7.1.zip"
echo "4bfc5cdf97d750423bb3d1d40ed8e529bc92288924d9c65e18ff486acefac66c  /tmp/pjs.zip" | sha256sum -c -
curl -fsSL -o /tmp/lucide-font.zip "https://github.com/lucide-icons/lucide/releases/download/1.87.0/lucide-font-1.87.0.zip"
echo "ef149168fd0b12c3cc7e0478985fac6ca70ad6f5023b947564f63be228cf84b4  /tmp/lucide-font.zip" | sha256sum -c -
mkdir -p /usr/share/fonts/plus-jakarta-sans /usr/share/fonts/lucide /tmp/pjs /tmp/lucide
unzip -q -o /tmp/pjs.zip -d /tmp/pjs
cp /tmp/pjs/PlusJakartaSans-2.7.1/ttf/*.ttf /usr/share/fonts/plus-jakarta-sans/
cp /tmp/pjs/PlusJakartaSans-2.7.1/OFL.txt /usr/share/fonts/plus-jakarta-sans/OFL.txt
unzip -q -o /tmp/lucide-font.zip 'lucide-font/lucide.ttf' -d /tmp/lucide
cp /tmp/lucide/lucide-font/lucide.ttf /usr/share/fonts/lucide/lucide.ttf
fc-cache -f

### Idioma, teclado y zona horaria por defecto (Argentina / Latinoamerica)
echo 'LANG=es_AR.UTF-8' > /etc/locale.conf
# Hostname por defecto: NO se puede escribir /etc/hostname en el build (podman lo monta
# propio y la escritura se pierde). Un servicio lo fija al arrancar solo si esta vacio.
chmod 0755 /usr/libexec/quorzant-hostname /usr/libexec/quorzant-win /usr/libexec/quorzant-terminal /usr/libexec/quorzant-startmenu /usr/libexec/quorzant-gamemode /usr/libexec/quorzant-recent /usr/libexec/quorzant-net /usr/libexec/quorzant-osd /usr/libexec/quorzant-island /usr/libexec/quorzant-switch /usr/libexec/quorzant-controlcenter /usr/libexec/quorzant-apply-theme /usr/libexec/quorzant-lock /usr/libexec/quorzant-lockconf /usr/libexec/quorzant-lockstatus /usr/libexec/quorzant-stat /usr/libexec/quorzant-shield /usr/libexec/quorzant-rofi-config /usr/libexec/quorzant-rofi-power /usr/bin/quorzant-control /usr/bin/quorzant-settings /usr/bin/quorzant-tasks /usr/bin/quorzant-store /usr/libexec/quorzant-grub-windows
systemctl enable quorzant-hostname.service
# El asistente de primer inicio (plasma-setup) reescribe /etc/locale.conf (en la prueba v0.1
# dejo es_ES): este guard lo vuelve a es_AR UNA sola vez, justo despues del asistente.
chmod 0755 /usr/libexec/quorzant-locale-guard
systemctl enable quorzant-locale.path
# El instalador ya crea el usuario: el asistente de KDE (plasma-setup, viene en la imagen base)
# solo se interponia en el primer arranque.
systemctl mask plasma-setup.service
systemctl enable quorzant-grub-windows.service
mkdir -p /etc/xdg
printf '[Formats]\nLANG=es_AR.UTF-8\n\n[Translations]\nLANGUAGE=es_AR:es\n' > /etc/xdg/plasma-localerc
echo 'KEYMAP=la-latin1' > /etc/vconsole.conf
ln -sf ../usr/share/zoneinfo/America/Argentina/Buenos_Aires /etc/localtime
mkdir -p /etc/X11/xorg.conf.d
cat > /etc/X11/xorg.conf.d/00-keyboard.conf <<'EOF'
Section "InputClass"
    Identifier "Quorzant keyboard"
    MatchIsKeyboard "on"
    Option "XkbLayout" "latam"
EndSection
EOF
printf '[Layout]\nLayoutList=latam\nUse=true\n' > /etc/xdg/kxkbrc
dnf5 install -y langpacks-es

### Firefox como RPM en la imagen (politica de telemetria en /etc/firefox/policies) y navegador predeterminado
dnf5 install -y firefox firefox-langpacks
kwriteconfig6 --file /etc/xdg/kdeglobals --group General --key BrowserApplication firefox.desktop
for m in x-scheme-handler/http x-scheme-handler/https text/html; do
    kwriteconfig6 --file /etc/xdg/mimeapps.list --group 'Default Applications' --key "$m" firefox.desktop
done

### Centro de notificaciones, dock y herramientas del panel de control (repos oficiales de Fedora)
dnf5 install -y kvantum python3-gobject libadwaita gtk4 unzip


### Tema unificado "Quorzant Violeta": Catppuccin Mocha Mauve (GTK + Kvantum), Papirus violeta, cursor Bibata
# Todo son lanzamientos oficiales de cada autor, con version fija y SHA256 verificado.
fetch() { # url sha256 destino
    curl -fsSL -o "$3" "$1"
    echo "$2  $3" | sha256sum -c -
}
fetch "https://github.com/catppuccin/gtk/releases/download/v1.0.3/catppuccin-mocha-mauve-standard%2Bdefault.zip" \
    cbacdac6161f98c315fb86740e21426ef6dda64f0ad69157cf28f3a1dda446fe /tmp/catppuccin-gtk.zip
unzip -q -o /tmp/catppuccin-gtk.zip -d /usr/share/themes
fetch "https://github.com/ful1e5/Bibata_Cursor/releases/download/v2.0.7/Bibata-Modern-Classic.tar.xz" \
    7d3495864e5bbef02f5e77de760b2905903b63c71495a78ef6306d19a3b556d8 /tmp/bibata.tar.xz
tar -xJf /tmp/bibata.tar.xz -C /usr/share/icons
KV=71105d224fef95dd023691303477ce3eea487457
mkdir -p /usr/share/Kvantum/catppuccin-mocha-mauve
fetch "https://raw.githubusercontent.com/catppuccin/Kvantum/$KV/themes/catppuccin-mocha-mauve/catppuccin-mocha-mauve.kvconfig" \
    6a7887331cd38c852c60dc0f62341456ccc45a1670d4c0c22b405790fbdebc5f /usr/share/Kvantum/catppuccin-mocha-mauve/catppuccin-mocha-mauve.kvconfig
fetch "https://raw.githubusercontent.com/catppuccin/Kvantum/$KV/themes/catppuccin-mocha-mauve/catppuccin-mocha-mauve.svg" \
    d9eabcdf2764d114faa5bb74fdaa0a3617184191741a7526d3ebfbd30606c3f8 /usr/share/Kvantum/catppuccin-mocha-mauve/catppuccin-mocha-mauve.svg
# Tema "QuorzantGlass": el mismo Catppuccin Mocha Mauve pero con ventanas translucidas y desenfoque
mkdir -p /usr/share/Kvantum/QuorzantGlass
cp /usr/share/Kvantum/catppuccin-mocha-mauve/catppuccin-mocha-mauve.svg /usr/share/Kvantum/QuorzantGlass/QuorzantGlass.svg
sed 's/^translucent_windows=false/translucent_windows=true/; s/^blurring=false/blurring=true/; s/^reduce_window_opacity=10/reduce_window_opacity=14/' \
    /usr/share/Kvantum/catppuccin-mocha-mauve/catppuccin-mocha-mauve.kvconfig > /usr/share/Kvantum/QuorzantGlass/QuorzantGlass.kvconfig
mkdir -p /etc/xdg/Kvantum
printf '[General]\ntheme=QuorzantGlass\n' > /etc/xdg/Kvantum/kvantum.kvconfig
# CSS de vidrio para GTK3/GTK4: tambien en /etc/skel (usuarios nuevos); los existentes lo reciben al iniciar sesion
mkdir -p /etc/skel/.config/gtk-4.0 /etc/skel/.config/gtk-3.0
ln -sfn /usr/share/quorzant/gtk/gtk4.css /etc/skel/.config/gtk-4.0/gtk.css
ln -sfn /usr/share/quorzant/gtk/gtk3.css /etc/skel/.config/gtk-3.0/gtk.css

### Tema coherente: oscuro en GTK y Qt, iconos Papirus-Dark
mkdir -p /etc/gtk-3.0 /etc/gtk-4.0
for v in 3.0 4.0; do
    printf '[Settings]\ngtk-theme-name=catppuccin-mocha-mauve-standard+default\ngtk-icon-theme-name=Quorzant\ngtk-cursor-theme-name=Bibata-Modern-Classic\ngtk-font-name=Plus Jakarta Sans 10\ngtk-application-prefer-dark-theme=1\ngtk-cursor-theme-size=24
gtk-decoration-layout=:minimize,maximize,close\n' > "/etc/gtk-$v/settings.ini"
done
mkdir -p /etc/dconf/profile /etc/dconf/db/local.d
printf 'user-db:user\nsystem-db:local\n' > /etc/dconf/profile/user
cat > /etc/dconf/db/local.d/00-quorzant <<'EOF'
[org/gnome/desktop/interface]
color-scheme='prefer-dark'
gtk-theme='catppuccin-mocha-mauve-standard+default'
cursor-theme='Bibata-Modern-Classic'
icon-theme='Quorzant'
font-name='Plus Jakarta Sans 10'
monospace-font-name='JetBrains Mono 10'
EOF
dconf update || true
# Apps Qt: esquema de colores Breeze oscuro + iconos Papirus
[ -f /usr/share/color-schemes/BreezeDark.colors ] && cat /usr/share/color-schemes/BreezeDark.colors >> /etc/xdg/kdeglobals || true
kwriteconfig6 --file /etc/xdg/kdeglobals --group General --key ColorScheme BreezeDark
kwriteconfig6 --file /etc/xdg/kdeglobals --group Icons --key Theme Quorzant
for k in font menuFont toolBarFont; do kwriteconfig6 --file /etc/xdg/kdeglobals --group General --key $k "Plus Jakarta Sans,10,-1,5,50,0,0,0,0,0"; done
kwriteconfig6 --file /etc/xdg/kdeglobals --group General --key smallestReadableFont "Plus Jakarta Sans,8,-1,5,50,0,0,0,0,0"
kwriteconfig6 --file /etc/xdg/kdeglobals --group General --key fixed "JetBrains Mono,10,-1,5,50,0,0,0,0,0"

# Konsole (respaldo de la terminal): sin barra de menu ni de herramientas, solo la terminal limpia
sed -i 's|^Exec=konsole\(.*\)$|Exec=konsole --hide-toolbars --hide-menubar\1|' /usr/share/applications/org.kde.konsole.desktop || true

### Privacidad: sin conteo de usuarios (countme) ni telemetria propia
systemctl mask rpm-ostree-countme.timer
sed -i 's/^countme=.*/countme=0/' /etc/yum.repos.d/*.repo 2>/dev/null || true

### Licencias de los paquetes agregados (queda registrado dentro de la imagen)
mkdir -p /usr/share/doc/quorzant
rpm -q --qf '%{NAME} %{VERSION}-%{RELEASE} %{LICENSE}\n' papirus-icon-theme fastfetch cava kitty firefox hyprland waybar rofi swaybg foot cmatrix quickshell hyprland-plugins hyprlock hypridle hyprpolkitagent > /usr/share/doc/quorzant/THIRD-PARTY-RPM.txt

### Variante NVIDIA (drivers abiertos via akmods; el kernel NO debe cambiar)
if [[ "${ENABLE_NVIDIA:-0}" == "1" ]]; then
    IMAGE_NAME=kinoite /tmp/akmods-rpms/ublue-os/nvidia-install.sh

    KERNEL_VERSION="$(rpm -q --queryformat='%{VERSION}-%{RELEASE}.%{ARCH}' kernel-core)"
    if [[ "$KERNEL_VERSION" != "$KERNEL_BASE" ]]; then
        echo "ERROR: el kernel cambio durante la instalacion de NVIDIA ($KERNEL_BASE -> $KERNEL_VERSION)" >&2
        exit 1
    fi
    export DRACUT_NO_XATTR=1
    dracut --no-hostonly --kver "$KERNEL_VERSION" --reproducible --add ostree \
        -f "/usr/lib/modules/$KERNEL_VERSION/initramfs.img"
    chmod 0600 "/usr/lib/modules/$KERNEL_VERSION/initramfs.img"
fi
