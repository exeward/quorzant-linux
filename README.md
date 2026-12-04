# Quorzant Linux v0.2

Imagen de escritorio basada en [Universal Blue](https://universal-blue.org/) (`kinoite-main`: Fedora Kinoite con KDE Plasma), con marca propia, idioma español de Argentina/Latinoamérica y foco en privacidad.

> Estado: **v0.1, experimental**. Sin firma de imágenes (cosign desactivado en esta versión).

## Imágenes

| Imagen | Base | Estado |
| --- | --- | --- |
| `ghcr.io/exeward/quorzant-linux` | `ghcr.io/ublue-os/kinoite-main:latest` | Principal |
| `ghcr.io/exeward/quorzant-linux-nvidia` | `kinoite-main` + `ghcr.io/ublue-os/akmods-nvidia-open` | **Sin probar en hardware** |

La variante NVIDIA usa el tag de akmods que coincide con el kernel exacto de la base. Si no existe, solo falla ese build y la imagen normal sigue adelante.

## Qué cambia respecto de la base

- Nombre visible "Quorzant Linux" (`os-release`), logo y fondo por defecto.
- `rpm-ostree-countme.timer` enmascarado y `countme=0` en los repos. Sin telemetría propia. El workflow genera una auditoría de privacidad en el resumen de cada build.
- Español (`es_AR.UTF-8`), teclado `latam` y zona horaria `America/Argentina/Buenos_Aires` por defecto.

## Instalar / cambiar a esta imagen

```bash
sudo bootc switch ghcr.io/exeward/quorzant-linux:latest
```

La ISO se genera con el workflow **Build disk images** (GitHub Actions, ejecución manual). Si el paquete en GHCR es privado, hay que marcarlo como público en la configuración del paquete.

Con Secure Boot activado hay que enrolar la clave de Universal Blue (`ujust enroll-secure-boot-key`) y completar el enrolamiento al reiniciar.

## Créditos y licencias

- **Fedora Project**: Fedora Linux y Fedora Kinoite. "Fedora" es marca registrada de Red Hat, Inc.; este proyecto no está afiliado ni respaldado por Fedora. <https://fedoraproject.org/>
- **KDE**: KDE Plasma y aplicaciones (Okular, etc.), bajo sus licencias libres (GPL/LGPL, entre otras). <https://kde.org/>
- **Universal Blue**: imágenes `kinoite-main`, `akmods` y la [image-template](https://github.com/ublue-os/image-template) de la que parte este repo (Apache-2.0). <https://universal-blue.org/>
- Todo el software incluido conserva su licencia original. Este repositorio se distribuye bajo Apache-2.0 (ver `LICENSE`), **excepto** la marca Quorzant (nombre, logo y fondo en `system_files/usr/share/`), que no queda cubierta por esa licencia.

## Cambios de v0.2

- Firefox como RPM (politica de telemetria en `/etc/firefox/policies`), navegador predeterminado y anclado al dock.
- Ya no hay Flatpaks al primer inicio (Okular y Deja Dup quedaron fuera de la imagen).
- Look: monocromo con vidrio (blur), barra superior y dock flotantes, widgets de escritorio, Konsole "Quorzant", Papirus-Dark, fastfetch y starship en la terminal.
- Hostname por defecto `quorzant` y fondo de Quorzant en bloqueo e inicio de sesion (Plasma Login Manager).
- Atajos estilo Windows: Meta+E (archivos), Ctrl+Shift+Esc (monitor del sistema), Meta+Shift+S (captura), Meta+Tab (vista general).

### Limitaciones conocidas

- **Terminal:** kitty es la predeterminada (Ctrl+C = copiar si hay seleccion o interrumpir, Ctrl+V = pegar). Konsole sigue instalada y conserva Ctrl+Shift+C/V: reasignar sus Ctrl+C/A romperia SIGINT y readline.
- **Esquinas redondeadas en ventanas:** no aplicado. Opciones: efecto KWin "ShapeCorners" (KDE Store) o decoracion de ventana con esquinas redondeadas; hay que probarlo en Plasma 6.8 antes de adoptarlo.

## Cambios de v0.3

- **Escritorio Quorzant sobre Hyprland** (sesion "Quorzant (Hyprland)"): mosaico con huecos, esquinas squircle, vidrio con blur y animaciones con resorte. La configuracion esta en Lua (`/usr/share/quorzant/hypr/hyprland.lua`).
- Barra superior de Waybar (escritorios como puntos, reloj con fecha, grupo de estado), dock flotante estilo Apple y lanzador wofi con vidrio.
- **Isla dinamica** (Quickshell): capsula que se expande con resorte para volumen, musica y notificaciones.
- Widgets como terminales de vidrio (foot): fastfetch con logo propio, cava y cmatrix.
- Plasma queda instalado solo como sesion de respaldo, sin personalizacion propia; se retirara cambiando la base a una imagen sin KDE cuando Hyprland este validado en hardware real.
- Requiere aceleracion 3D en maquinas virtuales (en VirtualBox: Pantalla > "Habilitar aceleracion 3D"), si no Hyprland aborta al iniciar.
