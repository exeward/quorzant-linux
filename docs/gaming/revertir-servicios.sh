#!/bin/sh
# Quorzant: vuelve a habilitar los servicios deshabilitados por aplicar-servicios.sh. Uso: sudo sh revertir-servicios.sh y reiniciar.
systemctl enable ModemManager.service avahi-daemon.service avahi-daemon.socket mdmonitor.service \
    fedora-atomic-desktop-appstream-cache-refresh.service fedora-atomic-desktop-mandb-update.service
echo "Revertido. Reinicia."
