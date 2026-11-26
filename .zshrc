#
#    ███████╗███████╗██╗  ██╗██████╗  ██████╗
#    ╚══███╔╝██╔════╝██║  ██║██╔══██╗██╔════╝
#      ███╔╝ ███████╗███████║██████╔╝██║
#     ███╔╝  ╚════██║██╔══██║██╔══██╗██║
#    ███████╗███████║██║  ██║██║  ██║╚██████╗
#    ╚══════╝╚══════╝╚═╝  ╚═╝╚═╝  ╚═╝ ╚═════╝
#
#    Configuración ZSH Torrenava
#


# Variables ZSH
export ZSH="$HOME/.oh-my-zsh"

# Otras Configuraciones
export MICRO_TRUECOLOR="1"
#export FZF_DEFAULT_OPTS="--preview='batcat -pp --color=always {}'"
#export EZA_DEFAULT_OPTIONS="--icons"
zstyle ':omz:plugins:eza' 'icons' yes
zstyle ':completion:*' menu no
zstyle ':fzf-tab:complete:z:*' fzf-preview 'eza'

# Config ZSH
ZSH_THEME="" # robbyrussell
# Deshabilitado por usar Starship
HIST_STAMPS="dd/mm/yyyy"

# Homebrew (opcional)
if [[ -x /home/linuxbrew/.linuxbrew/bin/brew ]]; then
  eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
fi

# Plugins
plugins=(git zsh-autosuggestions zsh-syntax-highlighting you-should-use aliases sudo zsh-interactive-cd eza fzf zoxide fzf-tab)
# Es necesario activar fzf-tab con el comando "enable-fzf-tab".

# | Plugins Download Commands | Mantenidos en la carpeta Scripts
# git clone https://github.com/zsh-users/zsh-autosuggestions ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-autosuggestions
# git clone https://github.com/zsh-users/zsh-syntax-highlighting.git ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-syntax-highlighting
# git clone https://github.com/MichaelAquilina/zsh-you-should-use.git $ZSH_CUSTOM/plugins/you-should-use
# git clone https://github.com/Aloxaf/fzf-tab.git ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/fzf-tab

source $ZSH/oh-my-zsh.sh

# User configuration

# export MANPATH="/usr/local/man:$MANPATH"

# You may need to manually set your language environment
export LANG=es_ES.UTF-8
export LC_ALL=es_ES.UTF-8
export LANGUAGE=es_ES.UTF-8


# Preferred editor for local and remote sessions
if [[ -n $SSH_CONNECTION ]]; then
	export EDITOR='micro'
else
	export EDITOR='nano'
fi

# Función Extract
# Extráe cualquier archivo comprimido.
function extract {
 if [ $# -eq 0 ]; then
    # display usage if no parameters given
    echo "Usage: extract <path/file_name>.<zip|rar|bz2|gz|tar|tbz2|tgz|Z|7z|xz|ex|tar.bz2|tar.gz|tar.xz|.zlib|.cso|.zst>"
    echo "       extract <path/file_name_1.ext> [path/file_name_2.ext] [path/file_name_3.ext]"
 fi
    for n in "$@"; do
        if [ ! -f "$n" ]; then
            echo "'$n' - file doesn't exist"
            return 1
        fi

        case "${n%,}" in
            *.cbt|*.tar.bz2|*.tar.gz|*.tar.xz|*.tbz2|*.tgz|*.txz|*.tar)
                # Check if it's a gzipped tar file or just a tar file
                if [[ "$n" == *.tar.gz || "$n" == *.tgz ]]; then
                    tar zxvf "$n"
                else
                    tar xvf "$n"
                fi
                ;;
          *.lzma)      unlzma ./"$n"      ;;
          *.bz2)       bunzip2 ./"$n"     ;;
          *.cbr|*.rar)
                      if command -v unrar >/dev/null 2>&1; then
                          unrar x -ad ./"$n"
                      else
                          7z x ./"$n"
                      fi
                      ;;
          *.gz)        gunzip ./"$n"      ;;
          *.cbz|*.epub|*.zip) unzip ./"$n"   ;;
          *.z)         uncompress ./"$n"  ;;
          *.7z|*.apk|*.arj|*.cab|*.cb7|*.chm|*.deb|*.iso|*.lzh|*.msi|*.pkg|*.rpm|*.udf|*.wim|*.xar|*.vhd)
                       7z x ./"$n"        ;;
          *.xz)        unxz ./"$n"        ;;
          *.exe)       cabextract ./"$n"  ;;
          *.cpio)      cpio -id < ./"$n"  ;;
          *.cba|*.ace) unace x ./"$n"     ;;
          *.zpaq)      zpaq x ./"$n"      ;;
          *.arc)       arc e ./"$n"       ;;
          *.cso)       ciso 0 ./"$n" ./"$n.iso" && \
                            extract "$n.iso" && \rm -f "$n" ;;
          *.zlib)      zlib-flate -uncompress < ./"$n" > ./"$n.tmp" && \
                            mv ./"$n.tmp" ./"${n%.*zlib}" && rm -f "$n"   ;;
          *.dmg)
                      hdiutil mount ./"$n" -mountpoint "./$n.mounted" ;;
          *.tar.zst)  tar -I zstd -xvf ./"$n"  ;;
          *.zst)      zstd -d ./"$n"  ;;
          *)
                      echo "extract: '$n' - unknown archive method"
                      return 1
                      ;;
        esac
    done
}

function extractPorts() {
    if [ -z "$1" ]; then
        echo "Uso: extractPorts <archivo_nmap>"
        return 1
    fi

    ports="$(grep -oP '\d{1,5}/open' "$1" | awk '{print $1}' FS='/' | xargs | tr ' ' ',')"
    ip_address="$(grep -oP '\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}' "$1" | sort -u | head -n 1)"

    echo -e "\n[*] Extracting information...\n" > extractPorts.tmp
    echo -e "\t[*] IP Address: $ip_address" >> extractPorts.tmp
    echo -e "\t[*] Open ports: $ports\n" >> extractPorts.tmp

    if print -rn -- "$ports" | copy; then
        echo -e "[*] Ports copied to clipboard\n" >> extractPorts.tmp
    fi

    if command -v batcat &> /dev/null; then
        batcat extractPorts.tmp
    elif command -v bat &> /dev/null; then
        bat extractPorts.tmp
    else
        cat extractPorts.tmp
    fi

    rm extractPorts.tmp
}

alias zshc="micro ~/.zshrc" # ZSH Config
alias rzshc="source ~/.zshrc" # Reload ZSH Config

# Aliases Miscelaneos
if command -v dnf >/dev/null 2>&1; then
  alias update="sudo dnf upgrade --refresh -y"
elif command -v apt >/dev/null 2>&1; then
  alias update="sudo apt update && sudo apt upgrade -y"
fi
alias m="micro"
alias cd="z"
alias ci="zi"
alias open="xdg-open"
alias oc="opencode"

# Alias SSH (s) : Lista los hosts disponibles en el archivo de config de SSH.
alias s='ssh $(awk "/^Host /{print \$2}" ~/.ssh/config | fzf --prompt="ssh> ")'

# Aliases BAT
if command -v batcat >/dev/null 2>&1; then
  alias bat="batcat"
  alias cat="batcat -pp"
elif command -v bat >/dev/null 2>&1; then
  alias cat="bat -pp"
fi

# Aliases EZA (LS)
#alias ls='eza --color=always --group-directories-first --icons'
#alias ll='eza -la --icons --octal-permissions --group-directories-first'
#alias l='eza -bGF --header --git --color=always --group-directories-first --icons'
#alias llm='eza -lbGd --header --git --sort=modified --color=always --group-directories-first --icons'
#alias la='eza --long --all --group --group-directories-first'
#alias lx='eza -lbhHigUmuSa@ --time-style=long-iso --git --color-scale --color=always --group-directories-first --icons'

#alias lS='eza -1 --color=always --group-directories-first --icons'
alias lt='eza --tree --level=2 --color=always --group-directories-first --icons'
alias l.="eza -a | grep -E '^\.'"

export PATH="$HOME/.local/bin:$PATH"

# ═══ Portapapeles: copy / paste ══════════════════════════════════════════
# Backend: WSL (clip.exe) → Wayland (wl-clipboard) → X11 (xclip) → OSC 52
#   echo "Hola" | copy        paste | cat
#   copy "texto suelto"       paste > archivo.txt
#   copy < archivo.txt        paste -d, a b    (coreutils, sigue funcionando)

typeset -g _CLIP_BACKEND

function _clip_backend {
  if [[ -z $_CLIP_BACKEND ]]; then
    if { [[ -n $WSL_DISTRO_NAME ]] || grep -qi microsoft /proc/sys/kernel/osrelease 2>/dev/null } \
       && command -v clip.exe >/dev/null 2>&1; then
      _CLIP_BACKEND=wsl
    elif [[ -n $WAYLAND_DISPLAY ]] && command -v wl-copy >/dev/null 2>&1 \
                                     && command -v wl-paste >/dev/null 2>&1; then
      _CLIP_BACKEND=wayland
    elif [[ -n $DISPLAY ]] && command -v xclip >/dev/null 2>&1; then
      _CLIP_BACKEND=x11
    else
      _CLIP_BACKEND=none
    fi
  fi
  print -r -- $_CLIP_BACKEND
}

function copy {
  local buf rc
  if (( $# > 0 )); then
    buf=$(mktemp) && print -r -- "$*" >| "$buf"
  elif [[ -t 0 ]]; then
    print -u2 "copy: uso -> echo texto | copy  |  copy 'texto'  |  copy < archivo"
    return 1
  else
    buf=$(mktemp) && cat >| "$buf"
  fi
  [[ -n $buf ]] || return 1

  case $(_clip_backend) in
    wsl)
      # clip.exe espera UTF-16LE: sin iconv los acentos se rompen
      if command -v iconv >/dev/null 2>&1; then
        iconv -f UTF-8 -t UTF-16LE "$buf" | clip.exe
      else
        clip.exe < "$buf"
      fi ;;
    wayland) wl-copy < "$buf" ;;
    x11)     xclip -selection clipboard -in < "$buf" ;;
    none)
      # último recurso (SSH, sin entorno gráfico)
      if [[ -w /dev/tty ]] && command -v base64 >/dev/null 2>&1; then
        print -rn -- $'\e]52;c;'$(base64 -w0 < "$buf")$'\a' > /dev/tty
      else
        print -u2 "copy: sin backend de portapapeles (instala wl-clipboard)"
        rm -f -- "$buf"; return 1
      fi ;;
  esac
  rc=$?
  rm -f -- "$buf"
  return $rc
}

function paste {
  if (( $# > 0 )); then
    command paste "$@"          # coreutils: paste -d, a.txt b.txt
    return
  fi
  case $(_clip_backend) in
    wsl)     powershell.exe -NoProfile -NoLogo -Command '[Console]::Out.Write((Get-Clipboard -Raw))' ;;
    wayland) wl-paste ;;
    x11)     xclip -selection clipboard -out ;;
    *) print -u2 "paste: sin backend de portapapeles (instala wl-clipboard)"; return 1 ;;
  esac
}

# Starship
if command -v starship >/dev/null 2>&1; then
  eval "$(starship init zsh)"
fi

# fzf
if fzf --zsh &>/dev/null; then
	source <(fzf --zsh)
fi

# fzf-tab
if (( $+functions[enable-fzf-tab] )); then
  enable-fzf-tab
fi

# OpenCode
export PATH="$HOME/.opencode/bin:$PATH"
# opencode: secretos (versionados en repo privado, auto-export para {env:VAR})
[ -f "$HOME/.config/opencode/secrets.env" ] && { set -a; source "$HOME/.config/opencode/secrets.env"; set +a; }

# NVM (Node Version Manager)
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

# lolcat MOTD
if command -v lolcat &>/dev/null && [[ -f ~/Documents/MOTD.txt ]]; then
    lolcat ~/Documents/MOTD.txt
fi
