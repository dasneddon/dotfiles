#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 David Sneddon

set -euo pipefail

OS="$(uname -s)"
BLE_DIR="$HOME/.local/share/blesh"
BLE_SRC="$HOME/.local/src/ble.sh"
RELOAD_FLAG=false
INSTALL_FAILED=false
ZSH_DIR="${ZSH:-$HOME/.oh-my-zsh}"
ZSH_CUSTOM_DIR="${ZSH_CUSTOM:-$ZSH_DIR/custom}"
P10K_DIR="$ZSH_CUSTOM_DIR/themes/powerlevel10k"
ZSH_URL="https://github.com/ohmyzsh/ohmyzsh.git"
P10K_URL="https://github.com/romkatv/powerlevel10k.git"

# Never install user configuration as root.
if [[ "$EUID" -eq 0 ]]; then
    exit 1
fi

# Allow sudo authentication during interactive logins.
# Never prompt during non-interactive sessions.
if [[ -t 0 && -t 1 ]]; then
    SUDO=(sudo)
else
    SUDO=(sudo -n)
fi

install_package() {
    local package="$1"

    case "$OS" in
        Darwin)
            HOMEBREW_NO_AUTO_UPDATE=1 brew install "$package"
            ;;
        Linux)
            if command -v apt-get >/dev/null 2>&1; then
                "${SUDO[@]}" apt-get install -y "$package"
            elif command -v dnf >/dev/null 2>&1; then
                "${SUDO[@]}" dnf install -y "$package"
            elif command -v pacman >/dev/null 2>&1; then
                "${SUDO[@]}" pacman -S --needed --noconfirm "$package"
            elif command -v zypper >/dev/null 2>&1; then
                "${SUDO[@]}" zypper --non-interactive install "$package"
            else
                return 1
            fi
            ;;
    esac
}

ensure_command() {
    local cmd="$1"
    local package="${2:-$1}"
    local reload="${3:-false}"

    if ! command -v "$cmd" >/dev/null 2>&1; then
        if install_package "$package" &&
            command -v "$cmd" >/dev/null 2>&1; then

            printf 'Installed %s\n' "$package"

            if [[ "$reload" == true ]]; then
                RELOAD_FLAG=true
            fi
        else
            printf 'Could not install %s\n' "$package" >&2
            INSTALL_FAILED=true
        fi
    fi
}

# Common dependencies
ensure_command git
ensure_command gawk
ensure_command fzf fzf true
ensure_command zoxide zoxide true
ensure_command zsh

# Platform-specific dependencies
case "$OS" in
    Darwin)
        ensure_command gmake make
        MAKE="gmake"

        BREW_PREFIX="${HOMEBREW_PREFIX:-$(brew --prefix)}"
        COMPLETION_FILE="$BREW_PREFIX/etc/profile.d/bash_completion.sh"
        COMPLETION_PACKAGE="bash-completion@2"
        ;;

    Linux)
        ensure_command make
        MAKE="make"

        COMPLETION_FILE="/usr/share/bash-completion/bash_completion"
        COMPLETION_PACKAGE="bash-completion"
        ;;

    *)
        exit 0
        ;;
esac

# Install programmable completion if missing
if [[ ! -r "$COMPLETION_FILE" ]]; then
    if install_package "$COMPLETION_PACKAGE" &&
        [[ -r "$COMPLETION_FILE" ]]; then

        printf 'Installed Bash completion.\n'
        RELOAD_FLAG=true
    else
        printf 'Could not install Bash completion.\n' >&2
        INSTALL_FAILED=true
    fi
fi

# Install ble.sh only if it is missing.
if [[ ! -r "$BLE_DIR/ble.sh" ]]; then
    printf 'Installing ble.sh...\n'

    mkdir -p "$HOME/.local/src"

    if [[ ! -d "$BLE_SRC/.git" ]]; then
        git clone --recursive \
            https://github.com/akinomyoga/ble.sh.git \
            "$BLE_SRC"
    fi

    git -C "$BLE_SRC" submodule update --init --recursive

    "$MAKE" -C "$BLE_SRC" \
        INSDIR="$BLE_DIR" install

    if [[ -r "$BLE_DIR/ble.sh" ]]; then
        printf 'ble.sh installation complete.\n'
        RELOAD_FLAG=true
    else
        printf 'ble.sh installation failed.\n' >&2
        INSTALL_FAILED=true
    fi
fi

# Report installation results to the calling script
if [[ "$INSTALL_FAILED" == true ]]; then
    exit 1
fi

# Install Oh My Zsh
if command -v zsh >/dev/null 2>&1; then
    if [[ ! -r "$ZSH_DIR/oh-my-zsh.sh" ]]; then
        printf 'Installing Oh My Zsh...\n'

        if git clone --depth=1 "$ZSH_URL" "$ZSH_DIR" &&
            [[ -r "$ZSH_DIR/oh-my-zsh.sh" ]]; then

            printf 'Oh My Zsh installation complete.\n'
            RELOAD_FLAG=true
        else
            printf 'Oh My Zsh installation failed.\n' >&2
            INSTALL_FAILED=true
        fi
    fi

    # Install Powerlevel10k
    if [[ -r "$ZSH_DIR/oh-my-zsh.sh" &&
          ! -r "$P10K_DIR/powerlevel10k.zsh-theme" ]]; then

        printf 'Installing Powerlevel10k...\n'

        if mkdir -p "$ZSH_CUSTOM_DIR/themes" &&
            git clone --depth=1 "$P10K_URL" "$P10K_DIR" &&
            [[ -r "$P10K_DIR/powerlevel10k.zsh-theme" ]]; then

            printf 'Powerlevel10k installation complete.\n'
            RELOAD_FLAG=true
        else
            printf 'Powerlevel10k installation failed.\n' >&2
            INSTALL_FAILED=true
        fi
    fi
fi
# Report installation failure
if [[ "$INSTALL_FAILED" == true ]]; then
    exit 1
fi

# Signal whether a shell reload is required
if [[ "$RELOAD_FLAG" == true ]]; then
    exit 100
fi

exit 0
