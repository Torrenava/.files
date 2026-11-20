#!/usr/bin/env bash
#
# Entorno i3 para Debian/Ubuntu.
# Fedora no está soportado por este script (ver README).

set -o pipefail

if ! command -v apt-get >/dev/null 2>&1; then
    echo "Este script es solo para Debian/Ubuntu." >&2
    exit 1
fi

sudo apt-get update
sudo apt-get install -y \
    i3 picom polybar feh dmenu \
    brightnessctl network-manager-applet pavucontrol

# Permite cambiar el brillo como usuario normal
sudo usermod -aG video "$USER"

echo " [I] Completado. Cierra sesión y elige la sesión i3."
echo " [I] Para enlazar los dotfiles: cd ~/.files && stow --no-folding ."
