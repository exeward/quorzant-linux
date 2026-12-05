# PENDIENTE (cierre del 2026-12-05)

## Hecho
- Rama `v1-tienda-gaming` con tienda Flathub real, Modo juego, paquetes gaming (mangohud, gamescope, steam-devices) y servicios sobrantes deshabilitados.
- CI construye y publica `ghcr.io/exeward/quorzant-linux:v1-tienda-gaming` (build verde, run 47537923527). No toca `main` ni `latest`.
- En la VM `Pulsar-prueba`: `bootc switch` terminado (48 capas, 1,24 GiB en 43 min). Imagen **en cola para el próximo arranque** (digest sha256:5a1df8363b704a4b1889df180e59c301ce20d9c4abe1f910badce9b737bfaa15). **Todavía no se reinició** ni se verificó que arranque.
- Con `d.sh` se habían re-habilitado los 6 servicios en la imagen vieja antes del switch (las medidas "con d.sh" y "imagen nueva" van separadas en REPORTE.md).

## Falta (en orden)
1. Encender la VM (elige la imagen nueva sola), iniciar sesión, `sudo bootc status`: debe mostrar `v1-tienda-gaming` como Booted y `latest` como Rollback.
2. Verificar: `rpm -q mangohud gamescope steam-devices gamemode`, servicios deshabilitados, regla polkit, `quorzant-gamemode on/off`.
3. Medir con `sh docs/gaming/medir.sh` (2 min tras iniciar sesión), reiniciar y comparar arranque.
4. Probar tienda con clics (ficha, instalar, abrir, desinstalar), escalas 100/125/150 %, y `sudo bootc rollback`.
5. Completar columnas "Después" de REPORTE.md y decidir si está lista para tu PC (hoy: NO, falta todo lo anterior).

## Primer comando para mañana
Encender la VM:
`& "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" startvm Pulsar-prueba`
y dentro: `sudo bootc status`

## Notas
- Snapshots de la VM intactos: `recien-instalada`, `antes-etapa1-diseno`, `antes-v1-tienda-gaming`.
- Este commit usa `[skip ci]` para no reconstruir la imagen durante las pruebas.
