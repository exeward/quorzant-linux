# Quorzant Linux (Pulsar) v0.1

Imagen de escritorio basada en [Universal Blue](https://universal-blue.org/) (`kinoite-main`: Fedora Kinoite con KDE Plasma), con marca propia, idioma español de Argentina/Latinoamérica y foco en privacidad.

> Estado: **v0.1, experimental**. Sin firma de imágenes (cosign desactivado en esta versión).

## Imágenes

| Imagen | Base | Estado |
| --- | --- | --- |
| `ghcr.io/exeward/quorzant-linux` | `ghcr.io/ublue-os/kinoite-main:latest` | Principal |
| `ghcr.io/exeward/quorzant-linux-nvidia` | `kinoite-main` + `ghcr.io/ublue-os/akmods-nvidia-open` | **Sin probar en hardware** |

La variante NVIDIA usa el tag de akmods que coincide con el kernel exacto de la base. Si no existe, solo falla ese build y la imagen normal sigue adelante.

## Qué cambia respecto de la base

- Nombre visible "Quorzant Linux Pulsar" (`os-release`), logo y fondo por defecto.
- `rpm-ostree-countme.timer` enmascarado y `countme=0` en los repos. Sin telemetría propia. El workflow genera una auditoría de privacidad en el resumen de cada build.
- Español (`es_AR.UTF-8`), teclado `latam` y zona horaria `America/Argentina/Buenos_Aires` por defecto.
- Firefox, Okular y Déjà Dup como Flatpak, instalados **en el primer inicio** (requiere internet) para mantener la imagen y la ISO livianas. Firefox con telemetría desactivada por política.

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
- Mozilla Firefox y Déjà Dup (GNOME) se instalan desde Flathub, con sus propias licencias.
- Todo el software incluido conserva su licencia original. Este repositorio se distribuye bajo Apache-2.0 (ver `LICENSE`), **excepto** la marca Quorzant (nombre, logo y fondo en `system_files/usr/share/`), que no queda cubierta por esa licencia.
