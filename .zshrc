# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 David Sneddon

# Enable settings only in interactive sessions
[[ -o interactive ]] || return

# Prevent duplicate initialization
[[ -n "${_ZSHRC_LOADED:-}" ]] && return
_ZSHRC_LOADED=1

# Environment
export LANG=en_US.UTF-8
export EDITOR=vim
export VISUAL=vim

# Machine-local configuration
if [[ -r "$HOME/.zshrc.local" ]]; then
    source "$HOME/.zshrc.local"
fi

# Configure PATH without duplicates
typeset -U path PATH

for dir in "$HOME/bin" \
           "$HOME/.local/bin" \
           "$HOME/.cargo/bin" \
           /usr/local/go/bin; do
    [[ -d "$dir" ]] && path+=("$dir")
done

# Machine-specific paths
if [[ -r "$HOME/.path" ]]; then
    while IFS= read -r dir || [[ -n "$dir" ]]; do
        [[ -z "$dir" || "$dir" == \#* ]] && continue
        [[ "$dir" == /* && -d "$dir" ]] || continue
        path+=("$dir")
    done < "$HOME/.path"
fi

unset dir
export PATH

# Homebrew initialization
if [[ "$OSTYPE" == darwin* ]]; then
    if command -v brew >/dev/null 2>&1; then
        eval "$(brew shellenv)"
    elif [[ -x /opt/homebrew/bin/brew ]]; then
        eval "$(/opt/homebrew/bin/brew shellenv)"
    elif [[ -x /usr/local/bin/brew ]]; then
        eval "$(/usr/local/bin/brew shellenv)"
    fi
fi

# Dotfiles Git repository
dotfiles() {
    git -C "$HOME/dotfiles" "$@"
}

# Synchronize dotfiles and reload when necessary
sync-dotfiles() {
    local result=0

    command bash "$HOME/dotfiles/scripts/sync-dotfiles.sh" ||
        result=$?

    case "$result" in
        0)
            return 0
            ;;
        100)
            printf 'Reloading Zsh configuration...\n'
            fc -AI

            if [[ -o login ]]; then
                export DOTFILES_RELOADED=1
                exec "$commands[zsh]" -il
            else
                exec "$commands[zsh]" -i
            fi
            ;;
        *)
            printf 'Dotfiles synchronization failed.\n' >&2
            return "$result"
            ;;
    esac
}

# Synchronize on interactive login
if [[ -o login ]]; then
    if [[ "${DOTFILES_RELOADED:-0}" == 1 ]]; then
        unset DOTFILES_RELOADED
    elif [[ -f "$HOME/dotfiles/scripts/sync-dotfiles.sh" ]]; then
        sync-dotfiles
    fi
fi

# Oh My Zsh
export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="powerlevel10k/powerlevel10k"

# General Oh My Zsh settings
CASE_SENSITIVE=false
HYPHEN_INSENSITIVE=false
COMPLETION_WAITING_DOTS=true
ENABLE_CORRECTION=false
HIST_STAMPS="yyyy-mm-dd"

# Nordic Agnoster color overrides
CURRENT_FG="#ECEFF4"
CURRENT_DEFAULT_FG="#ECEFF4"

# User and hostname
AGNOSTER_CONTEXT_BG="#3B4252"
AGNOSTER_CONTEXT_FG="#ECEFF4"

# Working directory
AGNOSTER_DIR_BG="#455B7A"
AGNOSTER_DIR_FG="#ECEFF4"

# Git status
AGNOSTER_GIT_CLEAN_BG="#3F6B68"
AGNOSTER_GIT_CLEAN_FG="#ECEFF4"

AGNOSTER_GIT_DIRTY_BG="#873F49"
AGNOSTER_GIT_DIRTY_FG="#ECEFF4"

AGNOSTER_GIT_BRANCH_STATUS=true
AGNOSTER_GIT_INLINE=false

# Command status
AGNOSTER_STATUS_BG="#434C5E"
AGNOSTER_STATUS_FG="#ECEFF4"
AGNOSTER_STATUS_RETVAL_FG="#BF616A"
AGNOSTER_STATUS_ROOT_FG="#D08770"
AGNOSTER_STATUS_JOB_FG="#88C0D0"
AGNOSTER_STATUS_RETVAL_NUMERIC=true

# Python virtual environment
AGNOSTER_VENV_BG="#B48EAD"
AGNOSTER_VENV_FG="#2E3440"

export VIRTUAL_ENV_DISABLE_PROMPT=1

# Always display username and hostname
DEFAULT_USER=""

# Nordic fzf colors
export FZF_DEFAULT_OPTS="\
--color=fg:#d8dee9,bg:#2e3440,hl:#88c0d0 \
--color=fg+:#eceff4,bg+:#434c5e,hl+:#88c0d0 \
--color=info:#81a1c1,prompt:#88c0d0,pointer:#88c0d0 \
--color=marker:#a3be8c,spinner:#81a1c1,header:#616e88 \
--border=rounded \
--height=40% \
--layout=reverse"

export FZF_CTRL_R_OPTS="\
--exact \
--preview 'echo {}' \
--preview-window down:3:wrap"

# Oh My Zsh plugins
plugins=(
    git
    sudo
    colored-man-pages
    tmux
    docker
    ssh-agent
)

# Enable optional plugins when installed
command -v fzf >/dev/null 2>&1 && plugins+=(fzf)
command -v zoxide >/dev/null 2>&1 && plugins+=(zoxide)

# Initialize Oh My Zsh
source "$ZSH/oh-my-zsh.sh"

# Right-hand clock and date
RPROMPT='%F{#D8DEE9}%K{#434C5E} %D{%I:%M:%S %p %m/%d/%y} %k%f'

# Configure colored directory listings
if [[ "$OSTYPE" == darwin* ]]; then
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

# Color words
colorword() {
    local color="$1"
    shift
    printf '\033[%sm%s\033[0m' "$color" "$*"
}

# Fastfetch
command -v fastfetch >/dev/null 2>&1 && fastfetch

# Identify operating system and distribution
OS="$(uname -s)"
DISTRO=""
DISTRO_LIKE=""
FAMILY="unknown"

if [[ "$OS" == Darwin ]]; then
    FAMILY="macos"
else
    read -r DISTRO DISTRO_LIKE < <(
        ID=""
        ID_LIKE=""

        if [[ -r /etc/os-release ]]; then
            source /etc/os-release
        elif [[ -r /usr/lib/os-release ]]; then
            source /usr/lib/os-release
        fi

        printf '%s %s\n' "${ID:-unknown}" "$ID_LIKE"
    )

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
            esac
            ;;
    esac
fi

# Configure package manager aliases
case "$FAMILY" in
    debian)
        alias update='sudo apt-get update && sudo apt-get upgrade -y'
        alias pkginstall='sudo apt-get install'
        alias pkgremove='sudo apt-get remove'
        alias pkgsearch='apt-cache search'

        printf 'Package manager recognized as %s based %s.\n' \
            "$(colorword 31 Debian)" \
            "$(colorword '1;31' APT)"
        ;;

    arch)
        if command -v yay >/dev/null 2>&1; then
            alias update='sudo pacman -Syu && yay -Sua'
        else
            alias update='sudo pacman -Syu'
        fi

        alias pkginstall='sudo pacman -S'
        alias pkgremove='sudo pacman -R'
        alias pkgsearch='pacman -Ss'

        printf 'Package manager recognized as %s.\n' \
            "$(colorword '1;34' Pacman)"
        ;;

    macos)
        if command -v brew >/dev/null 2>&1; then
            alias update='brew update && brew upgrade'
            alias pkginstall='brew install'
            alias pkgremove='brew uninstall'
            alias pkgsearch='brew search'

            printf 'Package manager recognized as %s.\n' \
                "$(colorword '1;35' Homebrew)"
        fi
        ;;

    suse)
        alias pkginstall='sudo zypper install'
        alias pkgremove='sudo zypper remove'
        alias pkgsearch='zypper search'

        case "$DISTRO" in
            opensuse-tumbleweed)
                alias update='sudo zypper dup'
                ;;
            opensuse-leap)
                alias update='sudo zypper ref && sudo zypper up'
                ;;
        esac

        printf 'Package manager recognized as %s.\n' \
            "$(colorword '1;32' Zypper)"
        ;;

    redhat)
        alias update='sudo dnf upgrade'
        alias pkginstall='sudo dnf install'
        alias pkgremove='sudo dnf remove'
        alias pkgsearch='dnf search'

        printf 'Package manager recognized as %s based %s.\n' \
            "$(colorword 31 RedHat)" \
            "$(colorword '1;34' DNF)"
        ;;

    slackware)
        alias update='sudo slackpkg update && sudo slackpkg install-new && sudo slackpkg upgrade-all'
        alias pkginstall='sudo slackpkg install'
        alias pkgremove='sudo slackpkg remove'
        alias pkgsearch='slackpkg search'

        printf 'Package manager recognized as %s.\n' \
            "$(colorword '1;34' Slackpkg)"
        ;;

    *)
        printf '%s\n' \
            "$(colorword '5;31' 'Zsh does not recognise this distribution.')"
        ;;
esac

unset OS DISTRO DISTRO_LIKE FAMILY

# The Fuck command correction
if command -v thefuck >/dev/null 2>&1; then
    eval "$(thefuck --alias)"
else
    printf 'Install The Fuck\n' >&2
fi

# Extended Zsh functionality
setopt AUTO_CD
setopt CORRECT
setopt EXTENDED_GLOB
setopt INTERACTIVE_COMMENTS
setopt AUTO_PUSHD
setopt PUSHD_IGNORE_DUPS

# Bash-like history configuration
HISTFILE="$HOME/.zsh_history"
HISTSIZE=100000
SAVEHIST=200000

setopt APPEND_HISTORY
setopt INC_APPEND_HISTORY
setopt EXTENDED_HISTORY
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_SAVE_NO_DUPS

# Vim-style command-line editing
bindkey -v
KEYTIMEOUT=10

# Familiar command-line navigation
bindkey '^A' beginning-of-line
bindkey '^E' end-of-line
bindkey '^W' backward-kill-word

# Preserve fuzzy history search in insert mode
if (( $+widgets[fzf-history-widget] )); then
    bindkey -M viins '^R' fzf-history-widget
fi

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh
