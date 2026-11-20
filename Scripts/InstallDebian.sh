#!/usr/bin/env bash
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/beddu.sh"

DOTFILES_DIR="$(dirname "$SCRIPT_DIR")"
REAL_HOME="$HOME"

APT_PACKAGES=(
    gpg bat curl wget fzf zsh eza stow micro
    gping traceroute net-tools vivid zoxide flameshot
    git unzip fontconfig lolcat xclip zstd
    unrar-free p7zip-full cabextract nala
    locales build-essential procps file
)

BREW_PACKAGES=(doge)
PIPX_PACKAGES=()

ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
BREW_PREFIX="/home/linuxbrew/.linuxbrew"

DRY_RUN=0
ASSUME_YES=0
DO_STOW=1

command_exists() { command -v "$1" &>/dev/null; }

usage() {
    cat <<EOF
Uso: $(basename "$0") [opciones]

Instalador de dotfiles para Debian/Ubuntu.

Opciones:
  -y, --yes      No preguntar nada (modo desatendido)
  -n, --dry-run  Mostrar los comandos de sistema sin ejecutarlos
      --no-stow  No enlazar los dotfiles con stow
  -h, --help     Mostrar esta ayuda
EOF
}

ask() {
    (( ASSUME_YES )) && return 0
    confirm "$@"
}

# Envoltorio de beddu.run que respeta --dry-run.
sys_run() {
    if (( DRY_RUN )); then
        pen 245 "  [dry-run] $*"
        return 0
    fi
    run "$@"
}

refresh_sudo() {
    (( DRY_RUN )) && return 0
    sudo -v || true
}

parse_args() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -y|--yes)     ASSUME_YES=1 ;;
            -n|--dry-run) DRY_RUN=1 ;;
            --no-stow)    DO_STOW=0 ;;
            -h|--help)    usage; exit 0 ;;
            *)            throw "Opción desconocida: $1"; usage; exit 2 ;;
        esac
        shift
    done
}

ensure_not_root() {
    if [[ "$(id -u)" -eq 0 ]]; then
        throw "Este script debe ejecutarse como tu usuario normal, no como root."
        exit 1
    fi
}

check_distro() {
    [[ -r /etc/os-release ]] || { throw "No se puede leer /etc/os-release"; exit 1; }
    # shellcheck disable=SC1091
    . /etc/os-release
    case " ${ID:-} ${ID_LIKE:-} " in
        *" debian "*|*" ubuntu "*) ;;
        *)
            throw "Este instalador es para Debian/Ubuntu (detectado: ${PRETTY_NAME:-desconocido})."
            pen "Si estás en Fedora, usa: Scripts/InstallFedora.sh"
            exit 1
            ;;
    esac
    check "Distro detectada: ${PRETTY_NAME:-$ID}"
}

ensure_sudo() {
    if ! command_exists sudo; then
        throw "sudo no está instalado."
        exit 1
    fi
    spin "Comprobando acceso a sudo..."
    if ! sudo true; then
        throw "No se pudo obtener sudo. Revisa tu contraseña/permisos."
        exit 1
    fi
    check "Acceso a sudo confirmado"
}

banner() {
    line
    pen bold cyan "  Torrenava DotFiles · Instalador Debian/Ubuntu"
    pen 245 "  Repo: $DOTFILES_DIR"
    line
}

step_packages() {
    pen bold cyan "Paquetes del sistema (apt)"
    line

    refresh_sudo
    spin "Actualizando índices de apt..."
    if ! sys_run sudo apt-get update; then
        throw "apt-get update falló"
        exit 1
    fi
    check "Índices actualizados"

    spin "Instalando paquetes base..."
    if ! sys_run sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y "${APT_PACKAGES[@]}"; then
        throw "apt-get install falló"
        exit 1
    fi
    check "Paquetes instalados"
}

step_locale() {
    pen bold cyan "Locale (es_ES.UTF-8)"
    line

    if ! command_exists locale-gen; then
        warn "locale-gen no disponible, se omite el locale"
        return
    fi
    if locale -a 2>/dev/null | grep -qiE '^es_ES\.utf-?8$'; then
        check "Locale es_ES.UTF-8 ya disponible"
        return
    fi

    spin "Generando locale es_ES.UTF-8..."
    if ! sys_run sudo locale-gen es_ES.UTF-8; then
        warn "No se pudo generar el locale es_ES.UTF-8"
        return
    fi
    check "Locale es_ES.UTF-8 generado"
}

step_ohmyzsh() {
    pen bold cyan "Oh My Zsh"
    line

    if [[ -f "$HOME/.oh-my-zsh/oh-my-zsh.sh" ]]; then
        check "oh-my-zsh ya instalado"
        return
    fi

    spin "Clonando oh-my-zsh..."
    if ! sys_run git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh"; then
        throw "La instalación de oh-my-zsh falló"
        if ! ask --default-yes "¿Continuar de todos modos?"; then
            exit 1
        fi
    else
        check "oh-my-zsh instalado"
    fi
}

step_zsh_plugins() {
    pen bold cyan "Plugins de Zsh"
    line

    local plugins_dir="${ZSH_CUSTOM}/plugins"
    (( DRY_RUN )) || mkdir -p "$plugins_dir"

    declare -A zsh_plugins=(
        ["zsh-autosuggestions"]="https://github.com/zsh-users/zsh-autosuggestions"
        ["zsh-syntax-highlighting"]="https://github.com/zsh-users/zsh-syntax-highlighting.git"
        ["you-should-use"]="https://github.com/MichaelAquilina/zsh-you-should-use.git"
        ["fzf-tab"]="https://github.com/Aloxaf/fzf-tab.git"
    )

    for name in "${!zsh_plugins[@]}"; do
        local dest="$plugins_dir/$name"
        if [[ -d "$dest" ]]; then
            check "Plugin $name ya instalado"
            continue
        fi
        spin "Clonando plugin: $name"
        if ! sys_run git clone "${zsh_plugins[$name]}" "$dest"; then
            throw "No se pudo clonar $name"
            if ! ask --default-yes "¿Continuar de todos modos?"; then
                exit 1
            fi
        else
            check "Plugin $name instalado"
        fi
    done
}

install_starship_upstream() {
    if (( DRY_RUN )); then
        pen 245 "  [dry-run] sh <instalador starship> -y --bin-dir $HOME/.local/bin"
        return 0
    fi
    local tmp_script
    tmp_script=$(mktemp)
    spin "Descargando instalador de starship..."
    if ! run curl -fsSL https://starship.rs/install.sh -o "$tmp_script"; then
        rm -f "$tmp_script"
        warn "No se pudo descargar el instalador de starship"
        return 1
    fi

    mkdir -p "$HOME/.local/bin"
    spin "Instalando starship en ~/.local/bin..."
    if ! sh "$tmp_script" -y --bin-dir "$HOME/.local/bin" >/tmp/starship-install.log 2>&1; then
        rm -f "$tmp_script"
        warn "La instalación de starship falló (ver /tmp/starship-install.log)"
        return 1
    fi
    rm -f "$tmp_script"
    export PATH="$HOME/.local/bin:$PATH"
    hash -r
    if command_exists starship; then
        check "starship instalado"
    else
        warn "starship instalado pero no está en PATH (reinicia la shell)"
    fi
}

step_starship() {
    pen bold cyan "Starship Prompt"
    line

    if command_exists starship; then
        check "starship ya instalado"
        return
    fi

    refresh_sudo
    spin "Instalando starship desde apt..."
    if sys_run sudo apt-get install -y starship && command_exists starship; then
        check "starship instalado"
        return
    fi

    if (( DRY_RUN )); then
        return 0
    fi

    warn "Paquete starship no disponible; usando el instalador oficial"
    install_starship_upstream
}

step_homebrew() {
    pen bold cyan "Homebrew"
    line

    if [[ -x "$BREW_PREFIX/bin/brew" ]]; then
        eval "$("$BREW_PREFIX/bin/brew" shellenv)" 2>/dev/null || true
        hash -r
    fi
    if command_exists brew; then
        check "Homebrew ya instalado"
        return
    fi

    refresh_sudo
    spin "Instalando prerequisitos de Homebrew..."
    if ! sys_run sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y build-essential procps curl file git; then
        warn "No se pudieron instalar los prerequisitos de Homebrew"
        return 1
    fi
    check "Prerequisitos de Homebrew listos"

    if (( DRY_RUN )); then
        pen 245 "  [dry-run] NONINTERACTIVE=1 bash <instalador Homebrew>"
        for pkg in "${BREW_PACKAGES[@]}"; do
            pen 245 "  [dry-run] brew install $pkg"
        done
        return 0
    fi

    local tmp_script
    tmp_script=$(mktemp)
    spin "Descargando instalador de Homebrew..."
    if ! run curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh -o "$tmp_script"; then
        rm -f "$tmp_script"
        warn "No se pudo descargar el instalador de Homebrew"
        return 1
    fi

    spin "Instalando Homebrew (puede tardar unos minutos)..."
    if ! NONINTERACTIVE=1 /bin/bash "$tmp_script" >/tmp/brew-install.log 2>&1; then
        rm -f "$tmp_script"
        warn "La instalación de Homebrew falló (ver /tmp/brew-install.log)"
        return 1
    fi
    rm -f "$tmp_script"
    check "Homebrew instalado"

    if [[ -x "$BREW_PREFIX/bin/brew" ]]; then
        eval "$("$BREW_PREFIX/bin/brew" shellenv)" 2>/dev/null || true
        hash -r
    fi

    for pkg in "${BREW_PACKAGES[@]}"; do
        spin "Instalando $pkg con Homebrew..."
        if sys_run brew install "$pkg"; then
            check "$pkg instalado"
        else
            warn "La instalación de $pkg falló"
        fi
    done
}

step_pipx() {
    pen bold cyan "pipx"
    line

    if [[ -x "$BREW_PREFIX/bin/brew" ]]; then
        eval "$("$BREW_PREFIX/bin/brew" shellenv)" 2>/dev/null || true
        hash -r
    fi
    if ! command_exists brew; then
        warn "Homebrew no disponible, se omite pipx"
        return
    fi

    if ! command_exists pipx; then
        spin "Instalando pipx con Homebrew..."
        if ! sys_run brew install pipx; then
            warn "La instalación de pipx falló"
            return
        fi
        check "pipx instalado"
    else
        check "pipx ya instalado"
    fi

    spin "Configurando el PATH de pipx..."
    if sys_run pipx ensurepath; then
        check "PATH de pipx configurado"
    else
        warn "pipx ensurepath falló"
    fi

    for pkg in "${PIPX_PACKAGES[@]}"; do
        spin "Instalando $pkg con pipx..."
        if sys_run pipx install "$pkg"; then
            check "$pkg instalado"
        else
            warn "La instalación de $pkg falló"
        fi
    done
}

step_nvm() {
    pen bold cyan "NVM (Node Version Manager)"
    line

    if [[ -s "$HOME/.nvm/nvm.sh" ]]; then
        check "nvm ya instalado"
        return
    fi

    if (( DRY_RUN )); then
        pen 245 "  [dry-run] bash <instalador nvm>"
        return 0
    fi

    local tmp_script
    tmp_script=$(mktemp)
    spin "Descargando instalador de nvm..."
    if ! run curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh -o "$tmp_script"; then
        rm -f "$tmp_script"
        warn "No se pudo descargar el instalador de nvm"
        return
    fi

    spin "Instalando nvm..."
    if (( DRY_RUN )); then
        pen 245 "  [dry-run] bash $tmp_script"
        rm -f "$tmp_script"
        return
    fi
    if ! bash "$tmp_script" >/tmp/nvm-install.log 2>&1; then
        rm -f "$tmp_script"
        warn "La instalación de nvm falló (ver /tmp/nvm-install.log)"
        return
    fi
    rm -f "$tmp_script"
    check "nvm instalado (sin Node todavía: ejecuta 'nvm install --lts')"
}

step_opencode() {
    pen bold cyan "OpenCode"
    line

    if command_exists opencode; then
        check "opencode ya instalado"
        return
    fi

    if (( DRY_RUN )); then
        pen 245 "  [dry-run] bash <instalador opencode>"
        return 0
    fi

    local tmp_script
    tmp_script=$(mktemp)
    spin "Descargando instalador de opencode..."
    if ! run curl -fsSL https://opencode.ai/install -o "$tmp_script"; then
        rm -f "$tmp_script"
        warn "No se pudo descargar el instalador de opencode"
        return
    fi

    spin "Instalando opencode..."
    if (( DRY_RUN )); then
        pen 245 "  [dry-run] bash $tmp_script"
        rm -f "$tmp_script"
        return
    fi
    if ! bash "$tmp_script" >/tmp/opencode-install.log 2>&1; then
        rm -f "$tmp_script"
        warn "La instalación de opencode falló (ver /tmp/opencode-install.log)"
        return
    fi
    rm -f "$tmp_script"
    check "opencode instalado"
}

step_fonts() {
    pen bold cyan "Nerd Fonts (CascadiaCode)"
    line

    local font_dir="$HOME/.local/share/fonts"

    if [[ -f "$font_dir/CaskaydiaCoveNerdFontMono-Regular.ttf" ]]; then
        check "CascadiaCode Nerd Font ya instalada"
        return
    fi

    if (( DRY_RUN )); then
        pen 245 "  [dry-run] curl -fsSL -o <tmp>/CascadiaCode.zip <url de nerd-fonts>"
        pen 245 "  [dry-run] unzip <tmp>/CascadiaCode.zip -d $font_dir"
        return 0
    fi

    spin "Descargando CascadiaCode Nerd Font..."
    mkdir -p "$font_dir"

    local tmp_dir
    tmp_dir=$(mktemp -d)
    if ! run curl -fsSL -o "$tmp_dir/CascadiaCode.zip" \
        "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/CascadiaCode.zip"; then
        rm -rf "$tmp_dir"
        warn "No se pudo descargar la fuente CascadiaCode"
        return
    fi

    if ! run unzip -o "$tmp_dir/CascadiaCode.zip" -d "$font_dir"; then
        rm -rf "$tmp_dir"
        warn "No se pudo extraer la fuente CascadiaCode"
        return
    fi

    rm -rf "$tmp_dir"
    fc-cache -fv >/dev/null 2>&1 || true
    check "CascadiaCode Nerd Font instalada"
}

step_eza_theme() {
    pen bold cyan "Tema de eza (Catppuccin)"
    line

    local themes_dir="$HOME/.config/eza/themes"
    local theme_link="$HOME/.config/eza/theme.yml"

    if [[ -L "$theme_link" ]] || [[ -f "$theme_link" ]]; then
        check "El tema de eza ya está configurado"
        return
    fi

    spin "Clonando temas de eza..."
    if ! sys_run git clone https://github.com/eza-community/eza-themes.git "$themes_dir"; then
        warn "No se pudieron clonar los temas de eza"
        return
    fi
    check "Temas de eza clonados"

    if (( DRY_RUN )); then
        pen 245 "  [dry-run] ln -sf $themes_dir/themes/catppuccin-mocha.yml $theme_link"
        return 0
    fi

    spin "Enlazando tema Catppuccin..."
    mkdir -p "$(dirname "$theme_link")"
    if ! run ln -sf "$themes_dir/themes/catppuccin-mocha.yml" "$theme_link"; then
        warn "No se pudo enlazar el tema de eza"
        return
    fi
    check "Tema Catppuccin de eza enlazado"
}

step_micro_plugins() {
    pen bold cyan "Plugins de Micro"
    line

    if ! command_exists micro; then
        warn "micro no está instalado, se omiten los plugins"
        return
    fi

    local micro_plugins=(
        "fzf"
        "quoter"
        "detectindent"
        "filemanager"
        "palettero"
    )

    for plugin in "${micro_plugins[@]}"; do
        if [[ -d "$HOME/.config/micro/plug/$plugin" ]]; then
            check "Plugin $plugin de micro ya instalado"
            continue
        fi
        spin "Instalando plugin de micro: $plugin"
        if ! sys_run micro -plugin install "$plugin"; then
            warn "No se pudo instalar el plugin $plugin"
        else
            check "Plugin $plugin instalado"
        fi
    done
}

step_git_config() {
    pen bold cyan "Configuración de Git"
    line

    spin "Estableciendo micro como editor de git..."
    if ! sys_run git config --global core.editor "micro"; then
        warn "No se pudo establecer el editor de git"
        return
    fi
    check "Editor de git establecido a micro"
}

step_stow() {
    pen bold cyan "Dotfiles (stow)"
    line

    if (( ! DO_STOW )); then
        check "Enlace de dotfiles omitido (--no-stow)"
        return
    fi
    if ! command_exists stow; then
        warn "stow no está instalado, se omiten los enlaces"
        return
    fi

    if ! ask "¿Enlazar los dotfiles en $REAL_HOME con stow?"; then
        pen "Omitido. Ejecuta manualmente: cd $DOTFILES_DIR && stow --no-folding ."
        return
    fi

    local preview conflicts path
    preview=$(cd "$DOTFILES_DIR" && stow -n -v --no-folding -t "$REAL_HOME" . 2>&1 || true)
    conflicts=$(grep -oE 'existing target [^ ]+ since' <<<"$preview" | awk '{print $3}' || true)

    if [[ -n "$conflicts" ]]; then
        warn "Hay conflictos con archivos que ya existen:"
        while IFS= read -r path; do
            [[ -z "$path" ]] && continue
            printf '    %s\n' "$path"
        done <<<"$conflicts"

        if ! ask --default-no "¿Mover esos archivos a un backup y continuar?"; then
            pen "Cancelado. Resuelve los conflictos y ejecuta: cd $DOTFILES_DIR && stow --no-folding ."
            return
        fi

        local backup_dir
        backup_dir="$REAL_HOME/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"
        while IFS= read -r path; do
            [[ -z "$path" ]] && continue
            mkdir -p "$backup_dir/$(dirname "$path")"
            if (( DRY_RUN )); then
                pen 245 "  [dry-run] mv $REAL_HOME/$path $backup_dir/$path"
            else
                mv "$REAL_HOME/$path" "$backup_dir/$path"
            fi
        done <<< "$conflicts"
        check "Backup de conflictos en $backup_dir"
    fi

    spin "Enlazando dotfiles con stow..."
    if ! sys_run stow --no-folding -t "$REAL_HOME" -d "$DOTFILES_DIR" .; then
        throw "stow falló"
        pen "Resuelve los conflictos y ejecuta: cd $DOTFILES_DIR && stow --no-folding ."
        return 1
    fi
    check "Dotfiles enlazados"
}

step_shell() {
    pen bold cyan "Shell por defecto"
    line

    local zsh_path
    zsh_path="$(command -v zsh || true)"
    if [[ -z "$zsh_path" ]]; then
        warn "zsh no está instalado"
        return
    fi

    if [[ "${SHELL:-}" == "$zsh_path" ]]; then
        check "zsh ya es tu shell por defecto"
        return
    fi

    if ! command_exists chsh; then
        warn "chsh no está instalado; ejecuta manualmente: chsh -s $zsh_path"
        return
    fi

    if ! grep -qx "$zsh_path" /etc/shells 2>/dev/null; then
        spin "Añadiendo $zsh_path a /etc/shells..."
        if ! sys_run sudo sh -c "echo '$zsh_path' >> /etc/shells"; then
            warn "No se pudo actualizar /etc/shells"
            return
        fi
        check "zsh añadido a /etc/shells"
    fi

    if ! ask "¿Cambiar tu shell por defecto a zsh?"; then
        pen "Omitido. Ejecuta manualmente: chsh -s $zsh_path"
        return
    fi

    if (( DRY_RUN )); then
        pen 245 "  [dry-run] chsh -s $zsh_path"
        return
    fi
    if chsh -s "$zsh_path"; then
        check "Shell cambiado a zsh"
    else
        warn "chsh falló. Ejecuta manualmente: chsh -s $zsh_path"
    fi
}

summary() {
    line
    check "Instalación completada"
    pen "Reinicia la shell o ejecuta: exec zsh"
    pen "Si algo no aparece en PATH, cierra sesión y vuelve a entrar."
}

main() {
    parse_args "$@"
    banner
    ensure_not_root
    check_distro
    ensure_sudo

    if ! ask "¿Empezar la instalación?"; then
        pen "Instalación cancelada."
        exit 0
    fi

    step_packages
    line
    step_locale
    line
    step_ohmyzsh
    line
    step_zsh_plugins
    line
    step_starship
    line
    step_homebrew
    line
    step_pipx
    line
    step_nvm
    line
    step_opencode
    line
    step_fonts
    line
    step_eza_theme
    line
    step_micro_plugins
    line
    step_git_config
    line
    step_stow
    line
    step_shell

    summary
}

main "$@"
