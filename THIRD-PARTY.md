# Componentes de terceros

| Componente | Origen | Version | Licencia |
| --- | --- | --- | --- |
| Papirus icon theme | Repos de Fedora 45 (`papirus-icon-theme`) | 20250501 | GPL-3.0 |
| fastfetch | Repos de Fedora 45 | 2.68.1 | MIT |
| cava | Repos de Fedora 45 | 0.10.2 | MIT |
| kitty | Repos de Fedora 45 (`kitty`) | 0.48.2 | GPL-3.0 (segun GitHub; el RPM lo registra el build) |
| Firefox | Repos de Fedora 45 | 161.0 | MPL-2.0 (y otras, ver el RPM) |
| starship | Release oficial del autor (no esta en Fedora), URL y SHA256 fijados en `build_files/build.sh` | v1.27.0 | ISC (segun la API de GitHub) |
| Panel Colorizer | Release oficial de Luis Bocanegra, URL y SHA256 fijados en `build_files/build.sh` | v8.2.0 | GPL-3.0 (segun la API de GitHub) |

Las licencias de los RPM las registra el build dentro de la imagen, en `/usr/share/doc/quorzant/THIRD-PARTY-RPM.txt`
(salida de `rpm -q --qf`); esa salida manda sobre esta tabla, que es de referencia.
El fondo y el icono de la marca Quorzant no estan cubiertos por Apache-2.0.
