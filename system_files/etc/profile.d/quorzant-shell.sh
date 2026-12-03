# Quorzant Linux: resumen del sistema (fastfetch) al abrir la terminal y prompt starship.
# Solo en shells interactivos y una vez por sesion de terminal.
[ -n "${PS1-}" ] || return 0
[ -z "${QUORZANT_SHELL_INIT-}" ] || return 0
export QUORZANT_SHELL_INIT=1

if command -v fastfetch >/dev/null 2>&1; then
    fastfetch --logo small
fi

if command -v starship >/dev/null 2>&1; then
    export STARSHIP_CONFIG=/etc/quorzant/starship.toml
    eval "$(starship init bash)"
fi
