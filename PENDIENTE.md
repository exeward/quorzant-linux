# PENDIENTE: fuente de verdad (actualizado 2026-12-10)

Rama `v1-tienda-gaming`. No tocar `main`, `latest` ni la PC real. Commits chicos con `[skip ci]`; build solo cuando el usuario lo pida; sin ISO sin OK. Capturas solo de la ventana de la VM.

## Estado
- La imagen `:v1-tienda-gaming` publicada el 2026-12-10 incluye iconos, barra, Ajustes, Tienda y Alt+Tab. La VM `Pulsar-prueba` todavía corre esos cambios desde el árbol de desarrollo (`~/.local/share/qz`).
- 2026-12-10: imagen nueva construida y publicada, e ISO generada y probada en VM (ver "Hardware real").

## Hecho y probado en la VM
- Iconos del set (dock, 13 secciones de Ajustes, isla), logo púlsar, dock de 5 apps, barra con app activa y píldora CPU/RAM/VOL.
- Escala 100/125/150 % desde Ajustes (a 1920x1080; recentra y ajusta la ventana).
- Tienda: caché de catálogo. Tiempo hasta lista visible: 3,42 s sin caché, 1,99 s con caché (arranque Python/GTK ~1,7 s; construir lista ~0,1 s; máx. 60 elementos por vista, no hace falta carga perezosa). Medir: `QZ_TIMING=1 quorzant-store`.
- Opacidad: `gtk4.css` define `window_bg_color` con alfa 0,84 y ganaba al CSS de las apps; `opaque` de Hyprland no cambia el alfa del cliente. Apps Quorzant usan prioridad USER+1.
- Alt+Tab: cierra al soltar Alt (faltaba el atajo `ALT + ALT_L`), con Esc y a los 8 s.

## Sin probar
- Alt+Tab: cierre por clic fuera, por pérdida de foco y clic en una tarjeta.
- Núcleo de la isla: conserva la animación de giro (solo cuando suena música), pero son anillos concéntricos: **el giro no se ve**. Si se quiere visible, el icono necesita una marca asimétrica.
- Tienda con clics: ficha, instalar, abrir, desinstalar, actualizar. Escala 200 %.
- `sudo bootc rollback`; segundo reinicio con medidas; juego real, MangoHud/Gamescope, hardware real, Secure Boot.

## Falta, en orden
1. Revisar visual final y, con OK del usuario: push y un build único.
2. En la VM: `bootc upgrade`, repetir pruebas sobre la imagen (sin el árbol de desarrollo: borrar `~/.local/share/qz`, `~/.local/bin/quorzant-*`, `~/.config/hypr/hyprland.lua` y copiar el de `/usr/share/quorzant/hypr/`).
3. Tienda con clics y rollback.
4. Hardware real en disco de prueba. Hoy NO está lista para la PC principal.

## Hardware real (ver INFORME-HARDWARE.md)
Hecho (local, sin build): la ISO usa `v1-tienda-gaming` (la etiqueta sale de `disk_config/iso.toml` y el CI la lee); `%pre` que por defecto usa solo espacio libre y pide nombrar el disco y confirmar dos veces para borrarlo; servicio `quorzant-grub-windows` (entrada de Windows en `custom.cfg`); actualización de Flatpak a los 20 min con prioridad mínima.
Probado: `%pre` y script de GRUB con discos simulados; el sistema instalado arranca con Secure Boot activado (clon `Quorzant-SB-prueba`, `mokutil`: enabled).
Probado el 2026-12-10 con la ISO del run 48577252852 (VM `Quorzant-ISO-prueba`, disco con ESP de 300 MB, MSR y NTFS de prueba):
- `%pre` detecta Windows; ENTER instala solo en espacio libre y reutiliza la ESP.
- Las 3 particiones de Windows quedan con el mismo inicio y tamaño, y las huellas sha256 de los archivos de prueba son idénticas.
- GRUB muestra Quorzant y Windows (desde el segundo arranque).

Encontrado:
- En el primer arranque aparece el asistente de Plasma ("Empezar la configuración") aunque Anaconda ya creó el usuario. Falta desactivarlo.
- La lista de discos del `%pre` incluye `zram0` (solo estético).
- Anaconda avisa que la ESP es menor de 500 MiB; deja instalar.

SIN PROBAR: que la entrada Windows arranque un Windows real (el cargador de la VM era falso y volvió al menú), la ISO con Secure Boot, la opción BORRAR dentro de Anaconda, entrar a Hyprland en la instalación nueva.
Límite: dentro de la pantalla "Destino de la instalación" de Anaconda el usuario todavía puede borrar particiones a mano; eso no se controla desde el kickstart.

## Pruebas en la VM (lazo de desarrollo)
Servidor local en 127.0.0.1:8090 con `qz.tgz`; en la VM `sh ~/c.sh` recarga. Los archivos temporales del host se borran entre sesiones: hay que recrearlos. `hyprctl dispatch` y los cambios de monitor van en sintaxis Lua (`hl.dsp...`, `user.lua` + `hyprctl reload`).
