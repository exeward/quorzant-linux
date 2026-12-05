# REPORTE: rama v1-tienda-gaming

Base: rama `hyprland` (diseño nuevo, etapas 1 a 4). No se tocó `main` ni la imagen estable. Todas las pruebas se hicieron en la VM `Pulsar-prueba` (VirtualBox, 4 vCPU, 8 GB, gráfico VMSVGA). **Nada se probó en hardware real.**

## 1. Hecho y cómo se verificó

| Cambio | Cómo se verificó |
|---|---|
| Tienda con backend real de Flatpak/Flathub (`usr/bin/quorzant-store`) | En la VM: leyó el catálogo AppStream de Flathub (3381 apps en ~1 s, 2278 verificadas, 800 juegos / 924 trabajo / 733 multimedia / 49 seguridad), iconos reales (solo 2 apps sin icono), instalar y desinstalar `org.gnome.Calculator` con `flatpak` (rc=0, aparece y desaparece de `flatpak list`), permisos leídos con `flatpak remote-info --show-metadata`, tamaños de descarga e instalación, mensajes de error traducidos. La ventana abre y muestra Inicio con apps reales (captura de la VM). |
| Modo juego reversible (`usr/libexec/quorzant-gamemode`, Super+G, interruptor en Ajustes › Gaming) | En la VM: `on` crea `~/.config/quorzant/gamemode.lua`, para `hypridle` y pone el perfil de energía en `performance`; `off` borra el archivo, reinicia `hypridle` y vuelve a `balanced`. Aviso en la isla verificado. |
| Paquetes de juegos en la imagen: `mangohud`, `gamescope`, `steam-devices` (GameMode ya venía) | Solo se verificó que existen en los repositorios y sus tamaños (`dnf5 repoquery`). **No se instalaron ni se construyó la imagen.** |
| Servicios sobrantes deshabilitados en `build.sh` | Seleccionados con `systemctl list-unit-files` y `systemd-analyze critical-chain` de la VM. Medición antes/después: ver sección 2. |
| Regla polkit del Modo juego (`etc/polkit-1/rules.d/50-quorzant-modo-juego.rules`) | Sin probar (necesita la imagen). En la VM el cambio de perfil funcionó sin ella. |
| Hyprland en modo virtual: sin desenfoque, sombras ni animaciones cuando detecta una VM | Aplicado y visto en la VM. En hardware real se mantiene el diseño completo. |
| Iconos: ver sección 3 | Revisión de código y capturas de la VM. |

## 2. Tabla antes / después (VM, sesión recién iniciada, sin apps abiertas)

| Medida | Antes (imagen estable `latest`) | Imagen nueva `v1-tienda-gaming` | Notas |
|---|---|---|---|
| Arranque total | 34,5 s (kernel 3,7 + initrd 2,3 + usuario 28,6) | 29,6 s (kernel 3,4 + initrd 2,5 + usuario 23,6) | Medido tras el primer arranque de la imagen nueva, con los 6 servicios deshabilitados. Un solo arranque: es ruido de VM, no conclusión fina. |
| RAM usada | 1011 MB de 7905 MB | 1184 MB de 7905 MB | |
| CPU en reposo (top) | 55 % libre justo tras iniciar sesión (ruidoso en VM) | 69,2 % libre (ruidoso) | |
| Procesos | 228 | 204 | |
| Servicios activos | 32 | 30 | |
| Tamaño de `/usr` | 8743 MB (2023 paquetes) | 8854 MB (2055 paquetes) | +111 MB y +32 paquetes (mangohud, gamescope, steam-devices y dependencias). Descarga del cambio: 1,24 GiB (48 capas). |
| Servicios más lentos (blame) | appstream-cache-refresh 15,7 s, tuned 13,5 s, mandb-update 10,0 s, bootloader-update 9,4 s, ModemManager 7,7 s | Los 6 servicios sobrantes ya no aparecen; lo más lento son unidades de dispositivo de disco (~10,3 s, esperan al disco virtual) | |

**No se mide FPS.** En VM no es posible. Procedimiento para medirlo en hardware real: sección 6.

## 3. Estado de cada función

| Función | Estado |
|---|---|
| Buscar apps | funciona (probado la lógica sobre el catálogo real; sin probar escribir en el cuadro de búsqueda con el mouse) |
| Categorías (Juegos, Trabajo, Multimedia, Seguridad) | funciona la carga de datos; la categoría "Seguridad" solo tiene 49 apps porque Flathub marca poco con esa categoría |
| Ficha: descripción, versión, licencia, verificada, permisos, tamaño | funciona la obtención de datos; **la ficha no se vio en pantalla** |
| Permisos de cada app | funciona (parseo de `[Context]`); los nombres raros (por ejemplo `xdg-config/MangoHud`) salen sin traducir |
| "Verificada" | funciona; viene del campo `flathub::verification::verified` del catálogo (2278 de 3381) |
| Instalar | funciona por línea de comandos (`flatpak install --user`); **el botón con barra de progreso no se probó con clic** |
| Progreso | parcial: `flatpak` no entrega porcentajes si no hay terminal; la barra no avanza con datos reales, solo muestra "Instalando…" |
| Desinstalar | funciona por línea de comandos; botón sin probar con clic |
| Actualizar | sin probar |
| Abrir | sin probar |
| Errores claros | funciona la traducción de mensajes (ejemplo probado); falta probarlo con una caída real de red |
| Modo juego | parcial: aspecto, bloqueo y perfil de energía verificados; no se midió su efecto en un juego |
| MangoHud / Gamescope / steam-devices | sin probar (no instalados) |
| Steam | no preinstalado; se instala desde la Tienda. Sin probar |
| Iconos | parcial, ver más abajo |

### Inventario de iconos y licencias
- **Dock, menú de inicio, Tienda, Archivos:** tema `Quorzant` (propio, SVG, `usr/share/icons/Quorzant`), hereda de Papirus-Dark (GPL-3.0, solo como respaldo). Carpetas violeta: SVG propio.
- **Barras laterales, isla, centro de control, indicador:** fuente Lucide 1.87.0 (ISC), glifos en la barra de herramientas y en las apps.
- **Logo:** `usr/share/quorzant/logo/quorzant-logo.png` (oficial de Quorzant, 256 px). Es un PNG: se ve borroso a más de 256 px; falta una versión SVG.
- **Iconos de apps de Flathub:** los del propio catálogo (PNG 64 px, o 128 si no hay 64); se ven bien a 100 %, pueden verse suaves a 150 %.
- **Rotos o genéricos conocidos:** Música (Elisa) y Notas no existen instaladas en la imagen; 2 apps del catálogo sin icono; Papirus como respaldo mezcla estilos. **No se probó la escala 125 % y 150 %.**

## 4. Errores y riesgos conocidos
- El CI (`.github/workflows/build.yml`) **solo construye `main`** (push, PR a `main`, programado y manual) y **solo publica la imagen desde la rama por defecto**. Un push a `v1-tienda-gaming` no construye nada. Para construirla hay que lanzar el workflow a mano (construye pero no publica) o agregar un disparador y una etiqueta propia. No se modificó.
- Sin Quickshell/GTK de hardware real probado: la VM tiene gráfico por software y capturas poco fiables.
- `systemctl disable` de los servicios no se probó en la imagen nueva. En la VM se prepara el mismo cambio con script para medirlo.
- `steam-devices`, `mangohud` y `gamescope` aumentan la imagen unos 14 MB.
- El catálogo de la tienda es el de la instalación del sistema (`/var/lib/flatpak/appstream`); si el equipo no lo tiene, la tienda ofrece descargarlo.
- La Tienda instala por usuario (`--user`) y agrega el remoto `flathub` del usuario si falta; los runtimes se pueden duplicar con los del sistema.

## 5. Qué falta para instalarla en tu PC real (por prioridad)
1. Construir la imagen de esta rama (ver punto del CI) y arrancarla en una VM o en un disco de prueba antes de tocar tu PC.
2. Probar con clic: instalar, abrir, actualizar y desinstalar una app desde la ficha.
3. Secure Boot y firma de la imagen (necesario para Fortnite/EAC v2), tarea aparte.
4. Probar el Modo juego con un juego real y medir FPS con MangoHud.
5. Revisar escalas 125 % y 150 % en tu pantalla real y la versión SVG del logo.
6. Revisar que el Wi-Fi, Bluetooth y el audio funcionen en tu hardware (la VM no los tiene).

## 6. Comandos para probar y volver atrás
Medir (sin permisos): `sh docs/gaming/medir.sh`

Servicios sobrantes (con permisos de administrador):
- Aplicar: `sudo sh docs/gaming/aplicar-servicios.sh` y reiniciar
- Revertir: `sudo sh docs/gaming/revertir-servicios.sh` y reiniciar

Modo juego: `quorzant-gamemode on` / `off` / `status` / `toggle` (o Super+G, o Ajustes › Gaming). Revertir: `quorzant-gamemode off`.

Medir FPS en hardware real (mismo juego, misma escena, 3 repeticiones cada vez):
1. Instalar Steam desde la Tienda y activar MangoHud en el juego con la opción de lanzamiento `mangohud gamemoderun %command%`.
2. Registrar 60 s: `MANGOHUD_CONFIG=output_folder=$HOME/fps,log_duration=60,autostart_log=5 mangohud <juego>` (o la tecla de registro de MangoHud).
3. Comparar el promedio y el 1 % bajo con Modo juego apagado y encendido, y con la imagen estable.
4. Anotar CPU y RAM en reposo con `sh docs/gaming/medir.sh` antes de abrir el juego.

## 7. Verificación en la imagen nueva (2026-12-05)
Medido en la VM con la imagen `v1-tienda-gaming` arrancada (digest sha256:5a1df836...faa15). "Antes" es la imagen estable; la pasada intermedia con `d.sh` (servicios deshabilitados a mano sobre la imagen vieja) no se usa para comparar.

| Verificación | Resultado |
|---|---|
| `bootc status` | Booted `ghcr.io/exeward/quorzant-linux:v1-tienda-gaming`; Rollback `:latest`. Verificado. |
| MangoHud / Gamescope | Instalados y arrancan: `mangohud --version` v0.8.2, `gamescope` informa su versión. No se probaron con un juego. |
| 6 servicios | Los 6 `disabled / inactive`. Verificado. |
| Modo juego | `on`: perfil `performance`; `off`: vuelve a `balanced`. Verificado sin contraseña. El archivo de la regla polkit no se pudo listar como usuario (permiso denegado en el directorio), pero el cambio de perfil funcionó. |
| Tienda | Abre desde `/usr/bin/quorzant-store` de la imagen y muestra el catálogo real (Steam, LibreOffice, VLC, Bitwarden, OBS, Heroic, Prism). Captura de la VM. |
| Escalas 125 % y 150 % | **Sin probar de verdad**: las capturas salieron idénticas a 100 % (`hyprctl keyword monitor` no cambió la escala o la captura estaba vieja). |
| Tienda con clic (ficha, instalar, abrir, desinstalar) | **Sin probar**: VirtualBox no inyecta mouse. Solo se probó la lógica por línea de comandos. |
| Rollback (`bootc rollback` + reinicio) | **Sin probar** (hace falta contraseña y otro reinicio). |
| Segundo reinicio para comparar arranque | Sin hacer; un solo arranque medido. |
| Nota | En la VM el PATH tiene `~/.local/share/qz/...` (lazo de desarrollo) antes que `/usr/bin`. Las pruebas de la tienda usaron la ruta absoluta de la imagen. |

**¿Lista para instalar en tu PC real? No todavía.** Arranca y los cambios de imagen funcionan, pero faltan: tienda con clic, escalas, rollback, medición con juego real y hardware real.

## 8. Iconos nuevos y logo púlsar (2026-12-05)
Fuente: `quorzant-todo.zip` del usuario (SVG propios; PNG del púlsar en `logo/`, el `.ico` no se usa).
- **Tema `Quorzant`:** se copiaron los 59 archivos del zip con sus nombres `quorzant-*` (apps, ajustes en `scalable/apps`; carpetas en `scalable/places`; symbolic en `scalable/status`, nuevo, y `scalable/devices`). Además se sobrescribieron los nombres estándar que ya usan el dock, el menú y los gestores de archivos (terminal, archivos, monitor, ajustes, tienda, calculadora, capturas, editor, imágenes, carpetas, inicio, papelera, descargas, documentos, fotos, vídeos, música, disco). Firefox (`web-browser.svg`) no se tocó.
- **Dock por defecto:** Firefox, Terminal, Archivos, Tienda, Ajustes. Sin Steam ni juegos. Verificado en la VM (captura): 5 apps con los iconos nuevos. Los rayos diagonales son parte del diseño de los iconos.
- **Logo:** el púlsar se instaló en `hicolor` (16, 24, 32, 48, 64, 128, 256, 1024 px, nombre `quorzant-pulsar`) y en `/usr/share/quorzant/logo/quorzant-pulsar.png`; el botón de inicio del dock lo usa. Verificado en la VM. `quorzant-logo` (la Q) sigue como logo del sistema (os-release).
- **Sin hacer / sin probar:** los symbolic quedaron en el tema pero la isla y la barra siguen con sus iconos Lucide (un SVG con `currentColor` cargado desde QML saldría negro); los iconos de `ajustes/` no se enlazaron a la app Ajustes; no se revisó el aspecto a 125 % y 150 % (la prueba de escala no es fiable en la VM, ver sección 7); el icono del Monitor, Música y Notas ya no están en el dock.
