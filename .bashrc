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

source "$OSH"/oh-my-bash.sh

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

# Attach Bash Line Editor
if [[ -n "${BLE_VERSION:-}" ]]; then
    ble-attach
fi

# Always display username and hostname in Powerline prompt
if [[ "$OSH_THEME" == "powerline-icon" ]]; then
    function __powerline_user_info_prompt {
        local user_info=""
        local color=$USER_INFO_THEME_PROMPT_COLOR
        local secondary_color=$USER_INFO_THEME_PROMPT_SECONDARY_COLOR

        if [[ $THEME_CHECK_SUDO == true ]]; then
            if sudo -n cat <<< c3bcc5c 2>&1 | grep -q c3bcc5c; then
                color=${USER_INFO_THEME_PROMPT_COLOR_SUDO}
            fi
        fi

        case $POWERLINE_PROMPT_USER_INFO_MODE in
            sudo)
                if [[ $color == "$USER_INFO_THEME_PROMPT_COLOR_SUDO" ]]; then
                    user_info="!"
                fi
                ;;
            *)
                user_info="${USER}@${HOSTNAME}"
                if [[ -n "${SSH_CLIENT:-}" ]]; then
                    user_info="${USER_INFO_SSH_CHAR}${user_info}"
                fi
                ;;
        esac

        if [[ $user_info ]]; then
            local clock
            clock=$(date +"${OMB_THEME_POWERLINE_ICON_CLOCK-%X %D}")
            _omb_util_print "$OMB_THEME_POWERLINE_ICON_USER $user_info${clock:+ $clock}|$color|$secondary_color"
        fi
    }
fi
