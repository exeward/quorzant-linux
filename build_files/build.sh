#!/bin/bash
# Quorzant Linux (Pulsar) v0.1 - script de build compartido por ambas variantes.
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
set_osr PRETTY_NAME "Quorzant Linux Pulsar"
set_osr VARIANT "Pulsar"
set_osr VARIANT_ID "pulsar"
set_osr HOME_URL "https://github.com/exeward/quorzant-linux"
set_osr DOCUMENTATION_URL "https://github.com/exeward/quorzant-linux"
set_osr SUPPORT_URL "https://github.com/exeward/quorzant-linux/issues"
set_osr BUG_REPORT_URL "https://github.com/exeward/quorzant-linux/issues"
set_osr LOGO "quorzant-logo"
# ID/ID_LIKE se dejan como vienen (fedora) para no romper herramientas.

mkdir -p /usr/share/pixmaps
cp -f /usr/share/icons/hicolor/1024x1024/apps/quorzant-logo.png /usr/share/pixmaps/quorzant-logo.png
gtk-update-icon-cache -f /usr/share/icons/hicolor || true

cat > /usr/share/wallpapers/Quorzant/metadata.json <<'EOF'
{
    "KPlugin": {
        "Id": "Quorzant",
        "Name": "Quorzant Pulsar",
        "Authors": [{ "Name": "Quorzant" }],
        "License": "Todos los derechos reservados"
    }
}
EOF

# Fondo por defecto (escritorio y pantalla de bloqueo): reemplaza "Image=" en los
# archivos "defaults" de Plasma y de los temas look-and-feel.
while IFS= read -r f; do
    sed -i 's|^Image=.*|Image=/usr/share/wallpapers/Quorzant|' "$f"
done < <(grep -rl '^Image=' /usr/share/plasma --include=defaults 2>/dev/null || true)

### Idioma, teclado y zona horaria por defecto (Argentina / Latinoamerica)
echo 'LANG=es_AR.UTF-8' > /etc/locale.conf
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

### Paquetes: Firefox va como Flatpak (primer inicio); se quita el RPM duplicado
dnf5 remove -y firefox firefox-langpacks || true

### Privacidad: sin conteo de usuarios (countme) ni telemetria propia
systemctl mask rpm-ostree-countme.timer
sed -i 's/^countme=.*/countme=0/' /etc/yum.repos.d/*.repo 2>/dev/null || true

### Flatpaks de Quorzant al primer inicio (Firefox, Okular, Deja Dup)
chmod 0755 /usr/libexec/quorzant-flatpak-firstboot
systemctl enable quorzant-flatpak-firstboot.service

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
