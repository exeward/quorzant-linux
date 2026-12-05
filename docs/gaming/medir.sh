#!/bin/sh
# Quorzant: medicion de arranque, RAM, CPU en reposo y procesos. Uso: sh medir.sh   (esperar ~2 min despues de iniciar sesion, sin apps abiertas)
{
echo "== medicion $(date +%F_%T)  perfil=$(tuned-adm active 2>/dev/null | sed 's/.*: //')"
echo "arranque: $(systemd-analyze 2>/dev/null | head -1)"
echo "RAM usada MB: $(free -m | awk '/Mem:/{print $3}')  total: $(free -m | awk '/Mem:/{print $2}')"
echo "CPU en reposo (top, 2 muestras de 3 s): $(top -bn2 -d3 | grep '^%Cpu' | tail -1)"
echo "procesos: $(ps -e --no-headers | wc -l)  servicios activos: $(systemctl list-units --type=service --state=running --no-legend | wc -l)"
echo "tamano /usr MB: $(du -xsm /usr 2>/dev/null | cut -f1)  paquetes rpm: $(rpm -qa | wc -l)"
echo "gaming: $(rpm -q gamemode mangohud gamescope steam-devices 2>&1 | tr '\n' ' ')"
echo "arranque, servicios mas lentos:"; systemd-analyze blame 2>/dev/null | head -6
}
