# Preparación para hardware real (2026-12-10)

PC objetivo: escritorio AMD con gráficos integrados, UEFI, dual boot con Windows. Revisado por código y por lectura de la imagen en la VM. No se generó ninguna ISO ni se instaló nada.
**Veredicto: no instalar todavía en la PC principal.**

## 1. UEFI y Secure Boot
- OK: la imagen trae `shim-x64`, `grub2-efi-x64`, `bootupd`; kernel 7.3.6 compilado por Fedora; clave `akmods-ublue.der` y `ujust enroll-secure-boot-key`.
- Sin verificar: firma del `vmlinuz` y arranque de la ISO y del sistema con Secure Boot activado. Con kernel de Fedora debería arrancar; los módulos extra de uBlue pueden exigir enrolar la clave (`README.md`).

## 2. Instalador (`disk_config/iso.toml`, `build-disk.yml`)
- OK por código: el kickstart propio no tiene `clearpart`, `autopart`, `zerombr` ni `part`; el disco se elige a mano en Anaconda.
- Sin verificar: el kickstart final dentro de la ISO generada (hay que abrirla y leerlo antes de usarla) y probarla en una VM con un disco que simule Windows.
- Falta: **nada impide** que el usuario elija borrar Windows. No hay aviso propio ni guía. La confirmación depende de Anaconda (en modo automático puede bastar "Comenzar instalación").
- Falta: la ISO usa `:latest` (la imagen vieja, sin nada de `v1-tienda-gaming`) y su `%post` cambia a `:latest`.

## 3. Dual boot
- Sin verificar / probablemente falta: GRUB de las imágenes atómicas usa configuración fija; `os-prober` está instalado pero no hay evidencia de que se ejecute. Windows podría no salir en el menú (seguiría en el menú de arranque UEFI de la placa).
- Antes de instalar: guardar la clave de BitLocker, apagar "inicio rápido", copia de seguridad, dejar espacio libre creado desde Windows (60 GB o más).

## 4. Drivers y firmware
| Parte | Estado |
|---|---|
| Gráficos AMD (`amd-gpu-firmware`, Mesa DRI y Vulkan) | OK en la imagen; sin verificar en la PC |
| Wi-Fi (Intel, Realtek, MediaTek, Atheros, Broadcom) | OK en la imagen; sin verificar |
| Bluetooth (`bluez`) | OK en la imagen; sin verificar |
| Audio (`pipewire`, `wireplumber`, `alsa-sof-firmware`) | OK en la imagen; sin verificar |
| Suspensión | Sin verificar (la VM solo ofrece `s2idle`) |

## 5. Rendimiento
- Último arranque en la VM: 54,8 s (kernel 3,8 + initrd 3,6 + usuario 47,4). Otros arranques dieron ~30 s: varía mucho.
- Pesan: `NetworkManager` 25,9 s (probable efecto de la VM), `tuned` 8,7 s, `systemd-resolved` 5,2 s, `nsresourced` 5,0 s.
- `flatpak-system-update` tardó 4 min 21 s: usa red y disco después de arrancar; candidato a retrasar.
- Candidatos a apagar si no se usan: `cups` (impresora), `switcheroo-control` (una sola GPU), `gssproxy` y `sssd-kcm` (redes corporativas). Medir antes y después.
- No tocar: `firewalld`, `auditd`, actualizaciones, `tuned`, mitigaciones de CPU.

## 6. Modo live
- Falta: `anaconda-iso` es solo instalador. No hay sesión live para probar desde pendrive.

## Qué falta, de más a menos bloqueante
1. ISO desde la imagen correcta (publicar la versión final y apuntar `iso.toml` y el workflow a ella). **Chico** (más 1 h de build).
2. Probar la ISO en VM con disco tipo Windows: kickstart final, pantalla de particiones, que Windows quede intacto. **Medio**.
3. Menú de arranque con Windows (comprobar; si falta, entrada en `custom.cfg` o guía). **Chico a medio**.
4. Secure Boot activado en VM y en hardware. **Medio**.
5. Guía de instalación con avisos (qué disco, qué opción, BitLocker, copia). **Chico**.
6. Medio live o, como alternativa, instalar en un SSD o pendrive aparte para probar la PC sin tocar el disco. Live: **grande**; disco aparte: **chico**.
7. Probar en la PC: video, red, Bluetooth, audio, suspensión, juego real. **Medio**.
8. Ajustes de arranque y actualización de Flatpak. **Chico**.
