#!/bin/sh
# Quorzant: deshabilita los servicios sobrantes (los mismos que build.sh deshabilita en la imagen nueva).
# Uso: sudo sh aplicar-servicios.sh   y reiniciar. Se revierte con revertir-servicios.sh.
# NO toca firewalld, SELinux, auditd, actualizaciones, sssd, tuned ni mitigaciones de CPU.
systemctl disable ModemManager.service avahi-daemon.service avahi-daemon.socket mdmonitor.service \
    fedora-atomic-desktop-appstream-cache-refresh.service fedora-atomic-desktop-mandb-update.service
echo "Listo. Reinicia para medir."
