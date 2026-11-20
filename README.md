# Torrenava DotFiles

Dotfiles personales (zsh, starship, kitty, alacritty, i3, polybar, micro, wallpapers…)
gestionados con [GNU Stow](https://www.gnu.org/software/stow/).

## Requisitos

`git` y `curl`. El instalador se encarga del resto (incluido `stow`).

Clona el repo en `~/.files`:

```bash
git clone <url-del-repo> ~/.files
cd ~/.files
```

## Debian / Ubuntu

```bash
sudo apt install -y stow git
Scripts/InstallDebian.sh
```

Opcional, entorno i3 (solo Debian/Ubuntu):

```bash
Scripts/installi3.sh
```

## Fedora

```bash
sudo dnf install -y stow git
Scripts/InstallFedora.sh
```

## Detección automática

Si no quieres pensar en la distro:

```bash
Scripts/install.sh
```

Lee `/etc/os-release` y ejecuta `InstallDebian.sh` o `InstallFedora.sh` según corresponda.

## Opciones

Ambos instaladores aceptan:

| Opción | Efecto |
|---|---|
| `-y`, `--yes` | No preguntar nada (modo desatendido) |
| `-n`, `--dry-run` | Mostrar los comandos sin ejecutarlos |
| `--no-stow` | No enlazar los dotfiles |
| `-h`, `--help` | Ayuda |

Los instaladores **no actualizan** los paquetes del sistema: solo refrescan metadatos e
instalan lo que falta. Para actualizar, usa `sudo apt upgrade` / `sudo dnf upgrade`
o el alias `update`.

## Qué instala

- Paquetes base de la distro (zsh, eza, bat, fzf, micro, stow, herramientas de red…).
- Oh My Zsh y los plugins `zsh-autosuggestions`, `zsh-syntax-highlighting`,
  `you-should-use` y `fzf-tab`.
- Starship, NVM, OpenCode, Homebrew, pipx.
- Nerd Font CascadiaCode y el tema Catppuccin de eza.
- Plugins de micro.
- Enlaza los dotfiles con `stow --no-folding`.

## Notas

- **Homebrew** se instala en ambas distros. En Fedora requiere el grupo
  `development-tools` (lo instala el propio script).
- **Fedora** no necesita RPM Fusion: `unrar-free` está en los repositorios oficiales.
- `gping`, `vivid` y `nala` solo se instalan en Debian/Ubuntu (no están empaquetados
  en Fedora).
- **i3 solo en Debian/Ubuntu**. En Fedora no hay script de i3.
- Si `stow` encuentra archivos existentes, ofrece moverlos a
  `~/.dotfiles-backup-<fecha>/` antes de enlazar.

## Instalación manual (solo enlazar)

```bash
cd ~/.files
stow --no-folding .
```
