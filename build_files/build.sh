#!/bin/bash
# Quorzant Linux v0.2 - script de build compartido por ambas variantes.
set -ouex pipefail

# Copy the contents of system_files/ of the git repo to /
cp -avf "/ctx/system_files"/. /

### Kernel de la base (debe ser el esperado si se pidio verificarlo)
KERNEL_BASE="$(rpm -q --queryformat='%{VERSION}-%{RELEASE}.%{ARCH}' kernel-core)"
if [[ -n "${EXPECTED_KERNEL:-}" && "$KERNEL_BASE" != "$EXPECTED_KERNEL" ]]; then
    echo "ERROR: kernel de la base ($KERNEL_BASE) != esperado ($EXPECTED_KERNEL)" >&2
    exit 1
fi

### Marca: os-release, logo y fondo por defecto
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

# Fondo por defecto. En v0.1 solo se reemplazaba "Image=" en los "defaults" de los temas
# look-and-feel y NO tuvo efecto (se veia el fondo de Fedora). El paquete de fondo SI es valido
# (plasma-apply-wallpaperimage lo carga). Ahora el layout de primer inicio escribe la
# configuracion del fondo de forma explicita para cada escritorio.
while IFS= read -r f; do
    sed -i 's|^Image=.*|Image=/usr/share/wallpapers/QuorzantMono|' "$f"
done < <(grep -rl '^Image=' /usr/share/plasma --include=defaults 2>/dev/null || true)

for js in /usr/share/plasma/look-and-feel/*/contents/layouts/org.kde.plasma.desktop-layout.js; do
    [[ -f "$js" ]] || continue
    sed -i -E "s|^(\s*)(.*)\.wallpaperPlugin = 'org\.kde\.image';|&\n\1\2.currentConfigGroup = ['Wallpaper', 'org.kde.image', 'General'];\n\1\2.writeConfig('Image', 'file:///usr/share/wallpapers/QuorzantMono');|" "$js"
done
# Falla el build si el layout de Fedora no quedo parcheado
grep -q "usr/share/wallpapers/QuorzantMono" /usr/share/plasma/look-and-feel/org.fedoraproject.fedora.desktop/contents/layouts/org.kde.plasma.desktop-layout.js

### Look Quorzant: valores por defecto del sistema (monocromo, vidrio, animaciones)
KW="kwriteconfig6"
$KW --file /etc/xdg/kdeglobals --group General --key ColorScheme BreezeDark
$KW --file /etc/xdg/kdeglobals --group General --key AccentColor 190,190,190
$KW --file /etc/xdg/kdeglobals --group General --key accentColorFromWallpaper false
$KW --file /etc/xdg/kdeglobals --group KDE --key AnimationDurationFactor 0.6
$KW --file /etc/xdg/kwinrc --group Plugins --key blurEnabled true
$KW --file /etc/xdg/kwinrc --group Plugins --key magiclampEnabled true
$KW --file /etc/xdg/kwinrc --group Effect-blurplugin --key BlurStrength 12
$KW --file /etc/xdg/kwinrc --group Effect-blurplugin --key NoiseStrength 6
$KW --file /etc/xdg/kwinrc --group Desktops --key Number 4
$KW --file /etc/xdg/kwinrc --group Desktops --key Rows 1
$KW --file /etc/xdg/konsolerc --group 'Desktop Entry' --key DefaultProfile Quorzant.profile
# Pantalla de bloqueo con el fondo Quorzant
$KW --file /etc/xdg/kscreenlockerrc --group Greeter --key WallpaperPlugin org.kde.image
$KW --file /etc/xdg/kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key Image file:///usr/share/wallpapers/QuorzantMono
# Paneles y widgets: se aplican una vez por usuario al iniciar sesion
chmod 0755 /usr/libexec/quorzant-look

### Tema de iconos y herramientas de terminal (repos oficiales de Fedora)
dnf5 install -y papirus-icon-theme fastfetch cava kitty
$KW --file /etc/xdg/kdeglobals --group Icons --key Theme Papirus-Dark

### kitty como terminal predeterminada (Konsole sigue instalada); Ctrl+Alt+T abre kitty
$KW --file /etc/xdg/kdeglobals --group General --key TerminalApplication kitty
$KW --file /etc/xdg/kdeglobals --group General --key TerminalService kitty.desktop
$KW --file /etc/xdg/kglobalshortcutsrc --group services --group org.kde.konsole.desktop --key _launch none
$KW --file /etc/xdg/kglobalshortcutsrc --group services --group kitty.desktop --key _launch "Ctrl+Alt+T"

### Starship: no esta en Fedora -> release oficial del autor, version fija y SHA256 verificado
STARSHIP_VERSION="v1.27.0"
STARSHIP_SHA256="3b94758850901717eb36aa1b53f8492c1322506ec6d41273bc6151e79ed8e4a1"
curl -fsSL -o /tmp/starship.tar.gz "https://github.com/starship/starship/releases/download/${STARSHIP_VERSION}/starship-x86_64-unknown-linux-gnu.tar.gz"
echo "${STARSHIP_SHA256}  /tmp/starship.tar.gz" | sha256sum -c -
tar -xzf /tmp/starship.tar.gz -C /usr/bin starship
chmod 0755 /usr/bin/starship

### Panel Colorizer (plasmoide, GPL-3.0): release oficial fijada y SHA256 verificado
PCOL_VERSION="v8.2.0"
PCOL_SHA256="631ede4029dca6cbdfe600fe4bb0f9e0620faf442ec0e377d315d66c4dceb893"
curl -fsSL -o /tmp/panel-colorizer.plasmoid "https://github.com/luisbocanegra/plasma-panel-colorizer/releases/download/${PCOL_VERSION}/plasmoid-panel-colorizer-${PCOL_VERSION}.plasmoid"
echo "${PCOL_SHA256}  /tmp/panel-colorizer.plasmoid" | sha256sum -c -
kpackagetool6 --type Plasma/Applet --global --install /tmp/panel-colorizer.plasmoid

### Escritorio de mosaico: Hyprland
# Hyprland NO esta en los repos oficiales de Fedora 45: viene del COPR de terceros pm4rcin/Hyprland
# (mantenido en https://github.com/LionHeartP/hyprlandRPM). Se activa solo durante el build.
dnf5 -y copr enable pm4rcin/Hyprland
dnf5 install -y hyprland waybar wofi swaybg foot cmatrix grim slurp wl-clipboard playerctl brightnessctl btop pavucontrol jetbrains-mono-fonts
dnf5 install -y xdg-desktop-portal-hyprland hyprland-guiutils || true
dnf5 -y copr disable pm4rcin/Hyprland

### Simbolos Nerd Font (iconos de Waybar): release oficial fijada y SHA256 verificado
NF_VERSION="v3.5.1"
NF_SHA256="01172f37db8543edb102e5cb5c64101c9f4686630804d49b419aa07b23a69996"
curl -fsSL -o /tmp/nf-symbols.tar.xz "https://github.com/ryanoasis/nerd-fonts/releases/download/${NF_VERSION}/NerdFontsSymbolsOnly.tar.xz"
echo "${NF_SHA256}  /tmp/nf-symbols.tar.xz" | sha256sum -c -
mkdir -p /usr/share/fonts/nerd-symbols
tar -xJf /tmp/nf-symbols.tar.xz -C /usr/share/fonts/nerd-symbols
fc-cache -f

### Licencias de los paquetes agregados (queda registrado dentro de la imagen)
mkdir -p /usr/share/doc/quorzant
rpm -q --qf '%{NAME} %{VERSION}-%{RELEASE} %{LICENSE}\n' papirus-icon-theme fastfetch cava kitty firefox hyprland waybar wofi swaybg foot cmatrix > /usr/share/doc/quorzant/THIRD-PARTY-RPM.txt

### Atajos estilo Windows (globales de KDE; Alt+Tab, Alt+F4, Meta+D, Meta+L y Meta+Izq/Der ya son los de KDE)
$KW --file /etc/xdg/kglobalshortcutsrc --group services --group org.kde.dolphin.desktop --key _launch "Meta+E"
$KW --file /etc/xdg/kglobalshortcutsrc --group services --group org.kde.plasma-systemmonitor.desktop --key _launch "Ctrl+Shift+Esc"
$KW --file /etc/xdg/kglobalshortcutsrc --group services --group org.kde.spectacle.desktop --key RectangularRegionScreenShot "Meta+Shift+S"
$KW --file /etc/xdg/kglobalshortcutsrc --group kwin --key Overview "Meta+Tab,Meta+W,Toggle Overview"

### Idioma, teclado y zona horaria por defecto (Argentina / Latinoamerica)
echo 'LANG=es_AR.UTF-8' > /etc/locale.conf
# Hostname por defecto: NO se puede escribir /etc/hostname en el build (podman lo monta
# propio y la escritura se pierde). Un servicio lo fija al arrancar solo si esta vacio.
chmod 0755 /usr/libexec/quorzant-hostname
systemctl enable quorzant-hostname.service
# El asistente de primer inicio (plasma-setup) reescribe /etc/locale.conf (en la prueba v0.1
# dejo es_ES): este guard lo vuelve a es_AR UNA sola vez, justo despues del asistente.
chmod 0755 /usr/libexec/quorzant-locale-guard
systemctl enable quorzant-locale.path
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
mkdir -p /etc/xdg
printf '[Layout]\nLayoutList=latam\nUse=true\n' > /etc/xdg/kxkbrc
dnf5 install -y langpacks-es

### Firefox como RPM en la imagen (politica de telemetria en /etc/firefox/policies) y navegador predeterminado
dnf5 install -y firefox firefox-langpacks
kwriteconfig6 --file /etc/xdg/kdeglobals --group General --key BrowserApplication firefox.desktop
for m in x-scheme-handler/http x-scheme-handler/https text/html; do
    kwriteconfig6 --file /etc/xdg/mimeapps.list --group 'Default Applications' --key "$m" firefox.desktop
done

### Privacidad: sin conteo de usuarios (countme) ni telemetria propia
systemctl mask rpm-ostree-countme.timer
sed -i 's/^countme=.*/countme=0/' /etc/yum.repos.d/*.repo 2>/dev/null || true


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
