# Quorzant Linux (Pulsar) v0.1
# Base: Universal Blue "kinoite-main" (Fedora Kinoite + ajustes de Universal Blue).
#
# Dos variantes con el mismo Containerfile y el mismo build.sh:
#   - quorzant-linux         (por defecto)
#   - quorzant-linux-nvidia  (--build-arg ENABLE_NVIDIA=1 --build-arg AKMODS_SRC=<imagen akmods> ...)

# Por defecto no hay stage de NVIDIA: se usa un stage vacio con /rpms
ARG AKMODS_SRC=no-nvidia

# Allow build scripts to be referenced without being copied into the final image
FROM scratch AS ctx
COPY build_files /
COPY system_files /system_files

# Stage vacio (variante sin NVIDIA)
FROM scratch AS no-nvidia
COPY --from=ctx /build.sh /rpms/placeholder

# Drivers NVIDIA (akmods-nvidia-open): el workflow pasa un tag con el kernel EXACTO de la base
FROM ${AKMODS_SRC} AS nvidia-akmods

# Base Image
FROM ghcr.io/ublue-os/kinoite-main:latest

ARG ENABLE_NVIDIA=0
ARG EXPECTED_KERNEL=""

### MODIFICATIONS
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    --mount=type=bind,from=nvidia-akmods,source=/rpms,target=/tmp/akmods-rpms \
    /ctx/build.sh

### LINTING
## Verify final image and contents are correct.
RUN bootc container lint
