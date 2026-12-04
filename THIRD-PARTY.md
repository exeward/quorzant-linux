# Componentes de terceros

| Componente | Origen | Version | Licencia |
| --- | --- | --- | --- |
| Papirus icon theme | Repos de Fedora 45 (`papirus-icon-theme`) | 20250501 | GPL-3.0 |
| fastfetch | Repos de Fedora 45 | 2.68.1 | MIT |
| cava | Repos de Fedora 45 | 0.10.2 | MIT |
| kitty | Repos de Fedora 45 (`kitty`) | 0.48.2 | GPL-3.0 (segun GitHub; el RPM lo registra el build) |
| Firefox | Repos de Fedora 45 | 161.0 | MPL-2.0 (y otras, ver el RPM) |
| starship | Release oficial del autor (no esta en Fedora), URL y SHA256 fijados en `build_files/build.sh` | v1.27.0 | ISC (segun la API de GitHub) |

Las licencias de los RPM las registra el build dentro de la imagen, en `/usr/share/doc/quorzant/THIRD-PARTY-RPM.txt`
(salida de `rpm -q --qf`); esa salida manda sobre esta tabla, que es de referencia.
El fondo y el icono de la marca Quorzant no estan cubiertos por Apache-2.0.

## Sesion Hyprland (opcional, "Quorzant (Hyprland)")

| Componente | Origen | Version | Licencia |
| --- | --- | --- | --- |
| Hyprland (+ portal, guiutils) | **COPR de terceros** `pm4rcin/Hyprland` (no esta en los repos oficiales de Fedora 45); se activa solo durante el build | 0.57.2 | BSD-3-Clause |
| hyprland-plugins (hyprbars), hyprlock, hypridle, hyprpolkitagent | **COPR de terceros** `pm4rcin/Hyprland` (igual que Hyprland) | ver `THIRD-PARTY-RPM.txt` | BSD-3-Clause (segun el proyecto; el RPM lo registra el build) |
| Waybar, wofi, swaybg, cmatrix, grim, slurp, wl-clipboard, playerctl, brightnessctl, btop, pavucontrol | Repos de Fedora 45 | ver `THIRD-PARTY-RPM.txt` | segun cada RPM |
| Quickshell (isla dinámica) | Repos de Fedora 45 (`quickshell`) | 0.2.1 | LGPL-3.0 (según el proyecto; el RPM lo registra el build) |
| JetBrains Mono | Repos de Fedora 45 (`jetbrains-mono-fonts`) | 2.304 | OFL-1.1 |
| Nerd Fonts Symbols Only | Release oficial de ryanoasis, URL y SHA256 fijados en `build_files/build.sh` | v3.5.1 | licencias mixtas (MIT y OFL, ver el LICENSE del archivo) |

El logo ASCII de fastfetch y las configuraciones de Waybar, kitty y cava son propios del proyecto (Apache-2.0).
