# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 David Sneddon

# Enable settings only in interactive sessions
case $- in
    *i*) ;;
    *) return ;;
esac

# Prevent duplicate initialization
if [[ -n "${_BASHRC_LOADED:-}" ]]; then
    return 0
fi
_BASHRC_LOADED=1

# Initialize Bash Line Editor
if [[ -t 0 && -t 1 &&
      -r "$HOME/.local/share/blesh/ble.sh" ]]; then
    source "$HOME/.local/share/blesh/ble.sh" --attach=none
fi

##Color Words
colorword() {
    local color="$1"
    shift
    printf '\033[%sm%s\033[0m' "$color" "$*"
}

#Local Exports

# Machine-local configuration
if [[ -r "$HOME/.bashrc.local" ]]; then
    source "$HOME/.bashrc.local"
fi

# Dotfiles Git repository
dotfiles() {
    git -C "$HOME/dotfiles" "$@"
}

# Synchronize dotfiles and reload Bash when necessary
sync-dotfiles() {
    if (( EUID == 0 )); then
        printf 'Error: Root dotfiles synchronization is disabled.\n' >&2
        return 1
    fi
    local status=0

    "$BASH" "$HOME/dotfiles/scripts/sync-dotfiles.sh" ||
        status=$?

    case "$status" in
        0)
            return 0
            ;;
        100)
            printf 'Reloading Bash configuration...\n'

            # Preserve current command history
            history -a

            # Preserve login shell status
            if shopt -q login_shell; then
                export DOTFILES_RELOADED=1
                exec "$BASH" -il
            else
                exec "$BASH" -i
            fi
            ;;
        *)
            printf 'Dotfiles synchronization failed.\n' >&2
            return "$status"
            ;;
    esac
}

export LANG=en_US.UTF-8
export EDITOR='vim'

##Oh-My-Bash
OSH="$HOME/.oh-my-bash"
OSH_CUSTOM="$HOME/.oh-my-bash-custom"
OSH_THEME="powerline-icon"
# OMB_CASE_SENSITIVE="true"
# OMB_HYPHEN_SENSITIVE="false"
# DISABLE_AUTO_UPDATE="true"
# export UPDATE_OSH_DAYS=13 #change auto-update timeframe
# DISABLE_LS_COLORS="true"
# DISABLE_AUTO_TITLE="true"
# ENABLE_CORRECTION="true"
COMPLETION_WAITING_DOTS="true"
# DISABLE_UNTRACKED_FILES_DIRTY="true"
# SCM_GIT_DISABLE_UNTRACKED_DIRTY="true"
# SCM_GIT_IGNORE_UNTRACKED="true"
HIST_STAMPS="[yyyy-mm-dd]"
#OMB_DEFAULT_ALIASES="check"
OMB_USE_SUDO=true
OMB_PROMPT_SHOW_PYTHON_VENV=true

completions=(
  git
  ssh
  docker
  system
  tmux
)

aliases=(
    general
)

plugins=(
    git
    bashmarks
    tmux
    colored-man-pages
    sudo
)

# Root receives manually deployed Oh My Bash updates only
if (( EUID == 0 )); then
    DISABLE_AUTO_UPDATE=true
fi

source "$OSH"/oh-my-bash.sh

# Automatically select Powerline OS/distribution icon
function __detect_os_icon {
    case "$(uname -s)" in
        Darwin)     printf '\uf302'; return ;;
        FreeBSD)    printf '\uf30c'; return ;;
        OpenBSD)    printf '\uf328'; return ;;
        NetBSD)     printf '\uf024'; return ;;
        DragonFly)  printf '\uf30c'; return ;;
        SunOS)      printf '\uf326'; return ;;
        CYGWIN*|MINGW*|MSYS*)
                    printf '\uf17a'; return ;;
    esac

    # Read distribution identification in an isolated subshell
    (
        ID=""
        ID_LIKE=""

        if [[ -r /etc/os-release ]]; then
            source /etc/os-release
        elif [[ -r /usr/lib/os-release ]]; then
            source /usr/lib/os-release
        fi

        case "$ID" in

            # Debian family
            debian)             printf '\uf306' ;;
            ubuntu)             printf '\uf31b' ;;
            linuxmint)          printf '\uf30e' ;;
            kali)               printf '\uf327' ;;
            raspbian)           printf '\uf315' ;;
            pop)                printf '\uf32a' ;;
            elementary)         printf '\uf309' ;;
            zorin)              printf '\uf32f' ;;
            devuan)             printf '\uf307' ;;
            deepin)             printf '\uf321' ;;
            parrot)             printf '\uf329' ;;
            mx|mxlinux)         printf '\uf33f' ;;
            tails)              printf '\uf343' ;;
            trisquel)           printf '\uf344' ;;
            neon)               printf '\uf331' ;;
            lxle)               printf '\uf33e' ;;
            loc-os|locos)       printf '\uf349' ;;
            vanilla)            printf '\uf366' ;;
            linuxlite)          printf '\uf31b' ;;
            antix)              printf '\uf306' ;;
            bodhi)              printf '\uf31b' ;;
            peppermint)         printf '\uf306' ;;
            dietpi)             printf '\uf315' ;;
            armbian)            printf '\uf306' ;;
            proxmox)            printf '\uf306' ;;

            # Arch family
            arch)               printf '\uf303' ;;
            cachyos)            printf '\uf385' ;;
            manjaro)            printf '\uf312' ;;
            endeavouros)        printf '\uf322' ;;
            garuda)             printf '\uf337' ;;
            artix)              printf '\uf31f' ;;
            archlabs)           printf '\uf31e' ;;
            archcraft)          printf '\uf345' ;;
            arcolinux)          printf '\uf346' ;;
            parabola)           printf '\uf340' ;;
            hyperbola)          printf '\uf33a' ;;
            crystal)            printf '\uf348' ;;
            xerolinux)          printf '\uf34a' ;;
            blackarch)          printf '\uf303' ;;
            archarm)            printf '\uf303' ;;
            steamos)            printf '\uf1b6' ;;

            # Red Hat family
            rhel)               printf '\uf316' ;;
            fedora)             printf '\uf30a' ;;
            centos)             printf '\uf304' ;;
            rocky)              printf '\uf32b' ;;
            almalinux)          printf '\uf31d' ;;
            nobara)             printf '\uf380' ;;
            coreos|rhcos|fcos)  printf '\uf305' ;;
            ol)                 printf '\uf316' ;;
            scientific)         printf '\uf316' ;;
            qubes)              printf '\uf342' ;;
            amzn)               printf '\uf270' ;;
            bazzite|bluefin|aurora)
                                printf '\uf30a' ;;

            # SUSE family
            opensuse-tumbleweed)
                                printf '\uf37d' ;;
            opensuse-leap)      printf '\uf37e' ;;
            opensuse*|suse|sles|sled)
                                printf '\uf314' ;;

            # Mandriva family
            mandriva|openmandriva)
                                printf '\uf311' ;;
            mageia)             printf '\uf310' ;;
            pclinuxos)          printf '\uf311' ;;

            # Gentoo family
            gentoo)             printf '\uf30d' ;;
            sabayon)            printf '\uf317' ;;
            funtoo)             printf '\uf30d' ;;
            calculate)          printf '\uf30d' ;;

            # Independent distributions
            alpine)             printf '\uf300' ;;
            slackware)          printf '\uf318' ;;
            void)               printf '\uf32e' ;;
            nixos)              printf '\uf313' ;;
            guix)               printf '\uf325' ;;
            solus)              printf '\uf32d' ;;
            aosc)               printf '\uf301' ;;
            puppy)              printf '\uf341' ;;
            postmarketos)       printf '\uf374' ;;
            openwrt)            printf '\uf382' ;;
            biglinux)           printf '\uf347' ;;
            clear-linux-os)     printf '\uf31a' ;;
            tinycore)           printf '\uf31a' ;;
            kaos)               printf '\uf31a' ;;
            chimera)            printf '\uf31a' ;;
            crux)               printf '\uf31a' ;;
            kiss)               printf '\uf31a' ;;
            adelie)             printf '\uf31a' ;;

            # Unknown distribution: detect parent family
            *)
                case " $ID_LIKE " in
                    *" arch "*)      printf '\uf303' ;;
                    *" ubuntu "*)    printf '\uf31b' ;;
                    *" debian "*)    printf '\uf306' ;;
                    *" rhel "*)      printf '\uf316' ;;
                    *" fedora "*)    printf '\uf30a' ;;
                    *" centos "*)    printf '\uf304' ;;
                    *" suse "*)      printf '\uf314' ;;
                    *" gentoo "*)    printf '\uf30d' ;;
                    *" alpine "*)    printf '\uf300' ;;
                    *" slackware "*) printf '\uf318' ;;
                    *)              printf '\uf31a' ;;
                esac
                ;;
        esac
    )
}

OMB_THEME_POWERLINE_ICON_USER="$(__detect_os_icon)"
unset -f __detect_os_icon

# Distribution-specific logo colors
case "$OMB_THEME_POWERLINE_ICON_USER" in
    $'\uf302') OS_ICON_COLOR='#ECEFF4' ;; # macOS
    $'\uf306') OS_ICON_COLOR='#D70A53' ;; # Debian
    $'\uf31b') OS_ICON_COLOR='#E95420' ;; # Ubuntu
    $'\uf303') OS_ICON_COLOR='#1793D1' ;; # Arch
    $'\uf30a') OS_ICON_COLOR='#51A2DA' ;; # Fedora
    $'\uf316') OS_ICON_COLOR='#EE0000' ;; # RHEL
    $'\uf32b') OS_ICON_COLOR='#10B981' ;; # Rocky
    $'\uf31d') OS_ICON_COLOR='#FF6F00' ;; # AlmaLinux
    $'\uf304') OS_ICON_COLOR='#932279' ;; # CentOS
    $'\uf30e') OS_ICON_COLOR='#87CF3E' ;; # Mint
    $'\uf327') OS_ICON_COLOR='#557C94' ;; # Kali
    $'\uf314') OS_ICON_COLOR='#73BA25' ;; # openSUSE
    $'\uf37d') OS_ICON_COLOR='#73BA25' ;; # Tumbleweed
    $'\uf37e') OS_ICON_COLOR='#73BA25' ;; # Leap
    $'\uf318') OS_ICON_COLOR='#5476A8' ;; # Slackware
    $'\uf32e') OS_ICON_COLOR='#478061' ;; # Void
    $'\uf30d') OS_ICON_COLOR='#B19CD9' ;; # Gentoo
    $'\uf300') OS_ICON_COLOR='#5DADE2' ;; # Alpine
    $'\uf313') OS_ICON_COLOR='#7EBAE4' ;; # NixOS
    $'\uf315') OS_ICON_COLOR='#C51A4A' ;; # Raspberry Pi
    $'\uf312') OS_ICON_COLOR='#35BF5C' ;; # Manjaro
    $'\uf32a') OS_ICON_COLOR='#48B9C7' ;; # Pop!_OS
    $'\uf309') OS_ICON_COLOR='#64BAFF' ;; # elementary
    $'\uf32f') OS_ICON_COLOR='#15A6F0' ;; # Zorin
    $'\uf307') OS_ICON_COLOR='#A80030' ;; # Devuan
    $'\uf321') OS_ICON_COLOR='#2CA7F8' ;; # Deepin
    $'\uf329') OS_ICON_COLOR='#15E0ED' ;; # Parrot
    $'\uf322') OS_ICON_COLOR='#9B59B6' ;; # EndeavourOS
    $'\uf337') OS_ICON_COLOR='#FF4081' ;; # Garuda
    $'\uf31f') OS_ICON_COLOR='#10A0CC' ;; # Artix
    $'\uf385') OS_ICON_COLOR='#00CC88' ;; # CachyOS
    $'\uf380') OS_ICON_COLOR='#A78BFA' ;; # Nobara
    $'\uf325') OS_ICON_COLOR='#FFCC00' ;; # Guix
    $'\uf342') OS_ICON_COLOR='#3874D8' ;; # Qubes
    $'\uf32d') OS_ICON_COLOR='#5294E2' ;; # Solus
    $'\uf310') OS_ICON_COLOR='#2397D4' ;; # Mageia
    $'\uf30c') OS_ICON_COLOR='#AB2B28' ;; # FreeBSD
    $'\uf328') OS_ICON_COLOR='#F2CA30' ;; # OpenBSD
    $'\uf024') OS_ICON_COLOR='#FF6600' ;; # NetBSD
    $'\uf17a') OS_ICON_COLOR='#00ADEF' ;; # Windows
    *)         OS_ICON_COLOR='#EBCB8B' ;; # Generic
esac

# Nord-compatible distribution identity palette
OS_IDENTITY_FG='#ECEFF4'

case "$OMB_THEME_POWERLINE_ICON_USER" in
    $'\uf302') OS_IDENTITY_BG='#D8DEE9'
               OS_IDENTITY_FG='#2E3440' ;; # macOS

    $'\uf306') OS_IDENTITY_BG='#77354D' ;; # Debian
    $'\uf31b') OS_IDENTITY_BG='#834B36' ;; # Ubuntu
    $'\uf303') OS_IDENTITY_BG='#285C75' ;; # Arch
    $'\uf30a') OS_IDENTITY_BG='#355778' ;; # Fedora
    $'\uf316') OS_IDENTITY_BG='#802F38' ;; # RHEL
    $'\uf32b') OS_IDENTITY_BG='#326050' ;; # Rocky
    $'\uf31d') OS_IDENTITY_BG='#80543A' ;; # AlmaLinux
    $'\uf304') OS_IDENTITY_BG='#654572' ;; # CentOS
    $'\uf30e') OS_IDENTITY_BG='#4C653C' ;; # Mint
    $'\uf327') OS_IDENTITY_BG='#36576B' ;; # Kali

    $'\uf314'|$'\uf37d'|$'\uf37e')
               OS_IDENTITY_BG='#416345' ;; # SUSE

    $'\uf318') OS_IDENTITY_BG='#465578' ;; # Slackware
    $'\uf32e') OS_IDENTITY_BG='#365C48' ;; # Void
    $'\uf30d') OS_IDENTITY_BG='#625477' ;; # Gentoo
    $'\uf300') OS_IDENTITY_BG='#315D78' ;; # Alpine
    $'\uf313') OS_IDENTITY_BG='#3C5978' ;; # NixOS
    $'\uf315') OS_IDENTITY_BG='#803A50' ;; # Raspberry Pi
    $'\uf312') OS_IDENTITY_BG='#32634E' ;; # Manjaro
    $'\uf32a') OS_IDENTITY_BG='#32636A' ;; # Pop!_OS
    $'\uf309') OS_IDENTITY_BG='#365C78' ;; # elementary
    $'\uf32f') OS_IDENTITY_BG='#345E80' ;; # Zorin
    $'\uf307') OS_IDENTITY_BG='#713344' ;; # Devuan
    $'\uf321') OS_IDENTITY_BG='#305D80' ;; # Deepin
    $'\uf329') OS_IDENTITY_BG='#30636A' ;; # Parrot
    $'\uf322') OS_IDENTITY_BG='#694575' ;; # EndeavourOS
    $'\uf337') OS_IDENTITY_BG='#784568' ;; # Garuda
    $'\uf31f') OS_IDENTITY_BG='#315F78' ;; # Artix
    $'\uf385') OS_IDENTITY_BG='#306459' ;; # CachyOS
    $'\uf380') OS_IDENTITY_BG='#62517C' ;; # Nobara
    $'\uf325') OS_IDENTITY_BG='#75602F' ;; # Guix
    $'\uf342') OS_IDENTITY_BG='#3B527D' ;; # Qubes
    $'\uf32d') OS_IDENTITY_BG='#365C78' ;; # Solus
    $'\uf310') OS_IDENTITY_BG='#345D76' ;; # Mageia
    $'\uf30c') OS_IDENTITY_BG='#78383B' ;; # FreeBSD
    $'\uf328') OS_IDENTITY_BG='#75602F' ;; # OpenBSD
    $'\uf024') OS_IDENTITY_BG='#805039' ;; # NetBSD
    $'\uf17a') OS_IDENTITY_BG='#305D80' ;; # Windows

    *)         OS_IDENTITY_BG='#4C566A' ;; # Nord fallback
esac

# Nord-inspired distribution accents
case "$OMB_THEME_POWERLINE_ICON_USER" in
    $'\uf306') OS_ACCENT='#D087A0' ;; # Debian
    $'\uf31b') OS_ACCENT='#D08770' ;; # Ubuntu
    $'\uf316') OS_ACCENT='#BF616A' ;; # RHEL
    $'\uf303') OS_ACCENT='#88C0D0' ;; # Arch
    $'\uf30a') OS_ACCENT='#81A1C1' ;; # Fedora
    $'\uf302') OS_ACCENT='#ECEFF4' ;; # macOS
    $'\uf385') OS_ACCENT='#8FBCBB' ;; # CachyOS
    $'\uf327') OS_ACCENT='#81A1C1' ;; # Kali
    $'\uf318') OS_ACCENT='#81A1C1' ;; # Slackware
    $'\uf30d') OS_ACCENT='#B48EAD' ;; # Gentoo
    $'\uf313') OS_ACCENT='#88C0D0' ;; # NixOS
    $'\uf322') OS_ACCENT='#B48EAD' ;; # EndeavourOS

    $'\uf314'|$'\uf37d'|$'\uf37e'|\
    $'\uf30e'|$'\uf32e'|$'\uf312'|$'\uf32b')
        OS_ACCENT='#A3BE8C' ;;

    *) OS_ACCENT='#88C0D0' ;;
esac

## Paths

# Common user binary directories
for dir in "$HOME/bin" "$HOME/.local/bin" "$HOME/.cargo/bin"; do
    [[ -d "$dir" ]] || continue

    case ":$PATH:" in
        *":$dir:"*) ;;
        *) PATH="${PATH:+$PATH:}$dir" ;;
    esac
done

unset dir
export PATH

# Machine-specific paths
if [[ -r "$HOME/.path" ]]; then
    while IFS= read -r dir || [[ -n "$dir" ]]; do
        [[ -z "$dir" || "$dir" == \#* ]] && continue
        [[ "$dir" == /* && -d "$dir" ]] || continue

        case ":$PATH:" in
            *":$dir:"*) ;;
            *) export PATH="${PATH:+$PATH:}$dir" ;;
        esac
    done < "$HOME/.path"
    unset dir
fi

##Fastfetch
command -v fastfetch >/dev/null 2>&1 && fastfetch

# Configure colored directory listings
if [[ "$(uname)" == "Darwin" ]]; then
    alias ls='ls -G'
else
    if command -v dircolors >/dev/null 2>&1; then
        if [[ -f "$HOME/.dircolors" ]]; then
            eval "$(dircolors -b "$HOME/.dircolors")"
        else
            eval "$(dircolors -b)"
        fi
    fi

    alias ls='ls --color=auto'
fi

#Dotfiles Git Repo
dotfiles() {
    git --git-dir="$HOME/.dotfiles" --work-tree="$HOME" "$@"
}
##Package Manager

# Identify operating system
OS="$(uname -s)"

# Identify Linux distribution
read -r DISTRO DISTRO_LIKE < <(
    ID=""
    ID_LIKE=""

    if [[ -r /etc/os-release ]]; then
        . /etc/os-release
    elif [[ -r /usr/lib/os-release ]]; then
        . /usr/lib/os-release
    fi

    printf '%s %s\n' "${ID:-unknown}" "$ID_LIKE"
)

# Identify distribution family
if [[ "$OS" == "Darwin" ]]; then
    FAMILY="macos"
else
    case "$DISTRO" in
        debian|ubuntu|linuxmint|kali|pop|raspbian)
            FAMILY="debian"
            ;;
        arch|manjaro|endeavouros|garuda|cachyos)
            FAMILY="arch"
            ;;
        opensuse*|sles|sled|suse)
            FAMILY="suse"
            ;;
        fedora|rhel|centos|rocky|almalinux|ol)
            FAMILY="redhat"
            ;;
        slackware)
            FAMILY="slackware"
            ;;
        *)
            case " $DISTRO_LIKE " in
                *" debian "*|*" ubuntu "*)
                    FAMILY="debian"
                    ;;
                *" arch "*)
                    FAMILY="arch"
                    ;;
                *" suse "*|*" opensuse "*)
                    FAMILY="suse"
                    ;;
                *" fedora "*|*" rhel "*|*" centos "*)
                    FAMILY="redhat"
                    ;;
                *" slackware "*)
                    FAMILY="slackware"
                    ;;
                *)
                    FAMILY="unknown"
                    ;;
            esac
            ;;
    esac
fi

# Fall back to legacy distribution release files
if [[ "$FAMILY" == "unknown" && "$OS" == "Linux" ]]; then
    if [[ -f /etc/debian_version ]]; then
        FAMILY="debian"
    elif [[ -f /etc/arch-release || -f /etc/manjaro-release ]]; then
        FAMILY="arch"
    elif [[ -f /etc/SuSE-release ]]; then
        FAMILY="suse"
    elif [[ -f /etc/redhat-release || -f /etc/fedora-release ]]; then
        FAMILY="redhat"
    elif [[ -f /etc/slackware-version ]]; then
        FAMILY="slackware"
    fi
fi

# Configure package manager aliases
case "$FAMILY" in

    debian)
        alias update="sudo apt-get update && sudo apt-get upgrade -y"
        alias pkginstall="sudo apt-get install"
        alias pkgremove="sudo apt-get remove"
        alias pkgsearch="apt-cache search"

        echo "Package manager recognized as $(colorword 31 Debian) based $(colorword '1;31' APT)."
        ;;

    arch)
        if command -v yay >/dev/null 2>&1; then
            alias update="sudo pacman -Syu && yay -Sua"

            echo "Package managers recognized as $(colorword '38;2;23;147;209' 'Arch Linux') based $(colorword '1;34' 'Pacman and Yay')."
        else
            alias update="sudo pacman -Syu"

            echo "Package manager recognized as $(colorword '38;2;23;147;209' 'Arch Linux') based $(colorword '1;34' Pacman)."
        fi

        alias pkginstall="sudo pacman -S"
        alias pkgremove="sudo pacman -R"
        alias pkgsearch="pacman -Ss"
        ;;

    macos)
        if command -v brew >/dev/null 2>&1; then
            alias update="brew update && brew upgrade"
            alias pkginstall="brew install"
            alias pkgremove="brew uninstall"
            alias pkgsearch="brew search"

            echo "Package manager recognized as $(colorword 35 macOS) based $(colorword '1;35' Homebrew)."
        else
            printf '%s\n' "$(colorword '5;31' 'Homebrew is not installed or not in PATH.')"
        fi
        ;;

    suse)
        alias pkginstall="sudo zypper install"
        alias pkgremove="sudo zypper remove"
        alias pkgsearch="zypper search"

        case "$DISTRO" in
            opensuse-tumbleweed)
                alias update="sudo zypper dup"

                echo "Package manager recognized as $(colorword 32 Zypper) for $(colorword 32 openSUSE) $(colorword '1;32' Tumbleweed)."
                ;;

            opensuse-leap)
                alias update="sudo zypper ref && sudo zypper up"

                echo "Package manager recognized as $(colorword 32 Zypper) for $(colorword 32 'openSUSE Leap')."
                ;;

            *)
                echo "Package manager recognized as $(colorword 32 SUSE) based $(colorword 32 Zypper)."
                printf '%s\n' "$(colorword '5;31' 'No update alias set, unsupported SUSE distribution.')"
                ;;
        esac
        ;;

    redhat)
        alias update="sudo dnf upgrade"
        alias pkginstall="sudo dnf install"
        alias pkgremove="sudo dnf remove"
        alias pkgsearch="dnf search"

        echo "Package manager recognized as $(colorword 31 RedHat) based $(colorword '1;34' DNF)."
        ;;

    slackware)
        alias update="sudo slackpkg update && sudo slackpkg install-new && sudo slackpkg upgrade-all"
        alias pkginstall="sudo slackpkg install"
        alias pkgremove="sudo slackpkg remove"
        alias pkgsearch="sudo slackpkg search"

        echo "Package manager recognized as $(colorword '38;2;66;116;185' Slackware) based $(colorword '1;34' Slackpkg)."
        ;;

    *)
        printf '%s\n' "$(colorword '5;31' 'Bash does not recognise this distribution, update dotfiles.')"
        ;;

esac

# Remove temporary variables
unset OS DISTRO DISTRO_LIKE FAMILY

# Nord Powerline color overrides
USER_INFO_THEME_PROMPT_COLOR="#3B4252"
USER_INFO_THEME_PROMPT_SECONDARY_COLOR="#ECEFF4"
USER_INFO_THEME_PROMPT_COLOR_SUDO="#873F49"

CWD_THEME_PROMPT_COLOR="#455B7A"

SCM_THEME_PROMPT_CLEAN_COLOR="#3F6B68"
SCM_THEME_PROMPT_DIRTY_COLOR="#873F49"
SCM_THEME_PROMPT_STAGED_COLOR="#80612F"
SCM_THEME_PROMPT_UNSTAGED_COLOR="#765580"

LAST_STATUS_THEME_PROMPT_COLOR="#873F49"
LAST_STATUS_THEME_PROMPT_COLOR_SUCCESS="#466B45"

CLOCK_THEME_PROMPT_COLOR="#434C5E"
PYTHON_VENV_THEME_PROMPT_COLOR="#B48EAD"
THEME_CHECK_SUDO=true
# The Fuck command correction
if command -v thefuck >/dev/null 2>&1; then
    eval "$(thefuck --alias)"
else
    echo "Install The Fuck" >&2
fi

# Extended Bash functionality
shopt -s globstar
shopt -s extglob
shopt -s autocd
shopt -s cdspell
shopt -s dirspell
shopt -s checkwinsize

# Cross-platform programmable completion
if [[ -z "${BASH_COMPLETION_VERSINFO[0]:-}" ]]; then
    case "$(uname -s)" in
        Darwin)
            if command -v brew >/dev/null 2>&1; then
                BREW_PREFIX="${HOMEBREW_PREFIX:-$(brew --prefix)}"

                if [[ -r "$BREW_PREFIX/etc/profile.d/bash_completion.sh" ]]; then
                    source "$BREW_PREFIX/etc/profile.d/bash_completion.sh"
                fi

                unset BREW_PREFIX
            fi
            ;;
        Linux)
            if [[ -r /usr/share/bash-completion/bash_completion ]]; then
                source /usr/share/bash-completion/bash_completion
            fi
            ;;
    esac
fi

# Intelligent directory navigation
if command -v zoxide >/dev/null 2>&1; then
    eval "$(zoxide init bash)"
fi

# Nordic fzf colors
export FZF_DEFAULT_OPTS="\
--color=fg:#d8dee9,bg:#2e3440,hl:#88c0d0 \
--color=fg+:#eceff4,bg+:#434c5e,hl+:#88c0d0 \
--color=info:#81a1c1,prompt:#88c0d0,pointer:#88c0d0 \
--color=marker:#a3be8c,spinner:#81a1c1,header:#616e88 \
--border=rounded \
--height=40% \
--layout=reverse"

# Bash history configuration
HISTSIZE=100000
HISTFILESIZE=200000
HISTCONTROL=ignoreboth:erasedups
HISTTIMEFORMAT='%F %T  '

shopt -s histappend
shopt -s cmdhist
shopt -s lithist

# Fuzzy history search configuration
export FZF_CTRL_R_OPTS="--exact --preview 'echo {}' --preview-window down:3:wrap"

# Vim-style command-line editing
set -o vi

# Customized Nordic Powerline segments
if [[ "$OSH_THEME" == "powerline-icon" ]]; then

    # Distribution logo badge
    function __powerline_os_badge_prompt {
        _omb_util_print \
            "${OMB_THEME_POWERLINE_ICON_USER}|${OS_ACCENT}|#2E3440"
    }

    # Username, hostname and privilege status
    function __powerline_user_info_prompt {
        local user_info="${USER}@${HOSTNAME}"
        local bg="$OS_IDENTITY_BG"
        local fg="$OS_IDENTITY_FG"

        # SSH indicator
        if [[ -n "${SSH_CLIENT:-}" ]]; then
            user_info="${USER_INFO_SSH_CHAR}${user_info}"
        fi

        # Privilege status
        if (( EUID == 0 )); then
            bg='#BF616A'
            fg='#ECEFF4'
            user_info=$'\uf0e7 '"$user_info"

        elif command -v sudo >/dev/null 2>&1 &&
             sudo -Nnv >/dev/null 2>&1; then
            bg='#EBCB8B'
            fg='#2E3440'
        fi

        _omb_util_print "${user_info}|${bg}|${fg}"
    }
    # Separate Nordic clock segment
    function __powerline_nord_clock_prompt {
        local clock
        clock=$(date +"${OMB_THEME_POWERLINE_ICON_CLOCK-%X %D}")

        [[ -n "$clock" ]] &&
            _omb_util_print "${clock}|#434C5E|#D8DEE9"
    }

    # Powerline segment order
    POWERLINE_PROMPT="os_badge user_info nord_clock scm python_venv ruby cwd"

fi

# Regenerate initial Powerline prompt
if [[ "$OSH_THEME" == "powerline-icon" ]]; then
    __powerline_prompt_command
fi

# Attach Bash Line Editor
if [[ -n "${BLE_VERSION:-}" ]]; then
    ble-attach
fi
