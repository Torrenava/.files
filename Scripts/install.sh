#!/usr/bin/env bash
#
# Shim de compatibilidad: detecta la distro y ejecuta el instalador correcto.
# Uso: Scripts/install.sh [opciones]   (las opciones se pasan tal cual)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ ! -r /etc/os-release ]]; then
    echo "No se puede leer /etc/os-release" >&2
    exit 1
fi
# shellcheck disable=SC1091
. /etc/os-release

case "${ID:-}" in
    fedora)
        exec "$SCRIPT_DIR/InstallFedora.sh" "$@"
        ;;
    debian|ubuntu)
        exec "$SCRIPT_DIR/InstallDebian.sh" "$@"
        ;;
esac

case " ${ID_LIKE:-} " in
    *" fedora "*)
        exec "$SCRIPT_DIR/InstallFedora.sh" "$@"
        ;;
    *" debian "*|*" ubuntu "*)
        exec "$SCRIPT_DIR/InstallDebian.sh" "$@"
        ;;
esac

echo "Distro no soportada: ${PRETTY_NAME:-${ID:-desconocida}}" >&2
echo "Ejecuta manualmente Scripts/InstallDebian.sh o Scripts/InstallFedora.sh" >&2
exit 1
