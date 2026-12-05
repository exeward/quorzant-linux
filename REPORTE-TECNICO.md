# REPORTE TÉCNICO: rama `v1-tienda-gaming` (2026-12-05)

Alcance: tienda Flathub real, iconos y logo, optimización para juegos. Todo se probó en la VM `Pulsar-prueba` (VirtualBox, 4 vCPU, 8 GB, gráfico VMSVGA por software). **Nada se probó en hardware real.** `main` y la imagen estable (`:latest`) no se tocaron. Complementa a `REPORTE.md` y `PENDIENTE.md`.

## 1. Estado de la rama y del CI
- Rama `v1-tienda-gaming`, creada desde `hyprland`. Último commit con iconos: `df0c3d1`.
- Imagen publicada: `ghcr.io/exeward/quorzant-linux:v1-tienda-gaming`, digest `sha256:5a1df836…faa15`, del build verde 47537923527. **Esa imagen NO incluye** los iconos nuevos, el logo púlsar ni el dock de 5 apps (son posteriores).
- Build 47571031072 (el de los iconos): **cancelado** a pedido tuyo (`completed cancelled`). No hay imagen con los iconos.
- Regla acordada desde ahora: commits chicos con `[skip ci]`; solo se construye cuando digas que todo está listo o lo pidas.
- Disparador de CI propio: solo `main` y `v1-tienda-gaming`; sin etiqueta de fecha pelada para no pisar `latest`.

## 2. Verificado (con evidencia)
| Qué | Evidencia |
|---|---|
| Imagen nueva arranca | `sudo bootc status`: Booted `:v1-tienda-gaming`, Rollback `:latest` (captura de la VM). |
| Descarga del cambio | 48 capas, 1,24 GiB en 43 min (509 KiB/s). Un primer intento se quedó sin tráfico ni disco ni CPU ~21 min; se cortó, no quedaron procesos colgados y el reintento funcionó. Causa no determinada. |
| `mangohud`, `gamescope` | Instalados y arrancan (`mangohud --version` v0.8.2; gamescope informa versión). Sin probar con un juego. |
| 6 servicios deshabilitados | `ModemManager`, `avahi-daemon` (+socket), `mdmonitor`, `appstream-cache-refresh`, `mandb-update`: todos `disabled / inactive`. |
| Modo juego | `on`: perfil `performance`, aviso; `off`: vuelve a `balanced`. Sin contraseña. |
| Tienda (datos) | Catálogo AppStream de Flathub: 3381 apps, 2278 verificadas, iconos reales; permisos con `flatpak remote-info --show-metadata`; instalar y desinstalar `org.gnome.Calculator` por línea de comandos, rc=0. |
| Tienda (ventana) | Abre desde `/usr/bin/quorzant-store` de la imagen: Inicio con Steam, LibreOffice, VLC, Bitwarden, OBS, Heroic, Prism Launcher (captura de la VM). |
| Dock e iconos (árbol de desarrollo, no imagen) | 5 apps (Firefox, Terminal, Archivos, Tienda, Ajustes) con iconos nuevos y púlsar en el botón de inicio (captura de la VM). |

## 3. Medidas (VM)
| Medida | Antes (estable) | Imagen nueva |
|---|---|---|
| Arranque total | 34,5 s | 29,6 s (kernel 3,4 + initrd 2,5 + usuario 23,6) |
| RAM usada | 1011 MB / 7905 MB | 1184 MB |
| Procesos | 228 | 204 |
| Servicios activos | 32 | 30 |
| CPU libre | ~55 % | ~69 % (ruidoso) |
| `/usr` | 8743 MB, 2023 paquetes | 8854 MB, 2055 paquetes (+111 MB, +32) |

Cautelas: un solo arranque por medida (sin repetir), VM con carga variable. Son indicios, no conclusiones. Las medidas intermedias con `d.sh` (servicios deshabilitados a mano en la imagen vieja) no se usan para comparar. **No se midió FPS** y no se afirma ganancia en juegos.

## 4. Hecho pero SIN probar
- Regla polkit del Modo juego (`50-quorzant-modo-juego.rules`): no pude listar el archivo como usuario (directorio protegido); el cambio de perfil funcionó, pero no está demostrado que sea por la regla.
- Tienda con clics: ficha, instalar, abrir, desinstalar, actualizar, buscar escribiendo, categorías. Solo la lógica por terminal.
- Barra de progreso de instalación: `flatpak` no entrega porcentaje sin terminal; solo muestra "Instalando…".
- Errores de red reales de la tienda (corte de conexión).
- Escalas 125 % y 150 %: **inconcluso**. Las capturas salieron idénticas a 100 % (`hyprctl keyword monitor` no cambió la escala o las capturas eran viejas). Hay que repetirlo de otra forma.
- Rollback: `sudo bootc rollback` + reinicio.
- Segundo reinicio para repetir medidas de arranque.
- Steam instalado desde la Tienda, Proton, MangoHud/Gamescope con un juego.
- Iconos nuevos dentro de una imagen construida (solo en el árbol de desarrollo de la VM).

## 5. Roto, limitado o riesgos
1. **Iconos fuera de la imagen:** nada de lo del zip está en la imagen publicada; falta construir.
2. **Isla y barra** siguen con iconos Lucide; **Ajustes** no usa los iconos de color de `ajustes/`; los symbolic del zip (`currentColor`) no se pueden cargar desde QML sin tintado (saldrían negros).
3. **Escalas:** cualquier problema de alineación a 125/150 % sigue sin descubrir.
4. **Logo del sistema:** sigue la Q en PNG de 256 px (se ve blando en grande); el púlsar solo se usa en el botón de inicio. Falta decidir cuál es el logo oficial en `os-release`, GRUB, pantalla de bloqueo y arranque, y una versión SVG.
5. **Iconos de terceros y Papirus:** el tema hereda de Papirus-Dark (GPL-3.0) como respaldo; los estilos se mezclan donde falta un icono propio.
6. **Dock sin Monitor ni Música:** se quitaron para dejar los 5 pedidos; Música/Notas no existen instaladas en la imagen.
7. **Catálogo de la tienda** depende de `/var/lib/flatpak/appstream`; instala por usuario (`--user`) y los runtimes pueden duplicarse con los del sistema.
8. **Entorno de pruebas frágil:** VirtualBox no inyecta mouse (no hay prueba con clics); las capturas de la VM a veces salen viejas; el teclado latino altera `& _ | ~ ; :` al teclear; el servidor local de desarrollo (puerto 8090) hay que levantarlo a mano tras apagar la PC; la VM tiene en el PATH el árbol de desarrollo (`~/.local/share/qz`) antes que `/usr/bin`.
9. **Modo juego:** no deshabilita mitigaciones de CPU, firewall, SELinux ni actualizaciones (decisión deliberada).
10. **Snapshots de la VM:** `recien-instalada`, `antes-etapa1-diseno`, `antes-v1-tienda-gaming` intactos. No hay snapshot de la imagen nueva.

## 6. Qué falta para tu PC real (por prioridad)
1. **Cerrar el diseño antes de construir:** isla (iconos), Ajustes (iconos de color), decisión del logo oficial. Luego un único build.
2. **Pruebas con clic de la tienda** (ficha, instalar, abrir, actualizar, desinstalar) en la VM con una herramienta de inyección de mouse (por ejemplo `/dev/uinput` dentro de la VM) o en un disco/USB de prueba con ratón real.
3. **Escalas 100/125/150 %** repetidas con un método comprobable (leer `hyprctl monitors` además de la captura).
4. **Rollback** de punta a punta y segundo reinicio con medidas repetidas (3 corridas).
5. **Prueba en hardware real, en un disco de prueba, no en el tuyo principal:** Wi-Fi, Bluetooth, audio, GPU (variante `nvidia` si aplica), Secure Boot, suspensión.
6. **Gaming real:** instalar Steam desde la Tienda, un juego con Proton, `mangohud gamemoderun %command%`, registrar FPS con y sin Modo juego (procedimiento en `REPORTE.md` sección 6).
7. **Secure Boot y firma de la imagen** (necesario para anti-trampas como EAC), tarea aparte.
8. **Versión SVG del logo** y limpieza de los iconos que siguen heredando de Papirus.

## 7. Comandos útiles
Ver imagen: `sudo bootc status`. Volver a la estable: `sudo bootc rollback` y reiniciar (luego se puede volver con otro rollback). Medir: `sh docs/gaming/medir.sh`. Modo juego: `quorzant-gamemode on|off|status|toggle` (Super+G). Servicios: `sudo sh docs/gaming/aplicar-servicios.sh` / `revertir-servicios.sh`. Seguir la rama a la estable: `sudo bootc switch ghcr.io/exeward/quorzant-linux:latest`.

## 8. ¿Está lista para tu PC real?
**No.** La imagen arranca y los cambios de sistema funcionan en la VM, pero la parte visual está a medio camino, no hay imagen con los iconos, y faltan tienda con clics, escalas, rollback y hardware real. No instalar en el disco principal hasta cumplir al menos los puntos 1 a 4 de la sección 6.
