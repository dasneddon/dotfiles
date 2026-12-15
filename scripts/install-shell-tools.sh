#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 David Sneddon

set -euo pipefail

OS="$(uname -s)"
BLE_DIR="$HOME/.local/share/blesh"
BLE_SRC="$HOME/.local/src/ble.sh"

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

    if ! command -v "$cmd" >/dev/null 2>&1; then
        install_package "$package" ||
            printf 'Could not install %s\n' "$package" >&2
    fi
}

# Common dependencies
ensure_command git
ensure_command gawk
ensure_command fzf
ensure_command zoxide

# Platform-specific dependencies
case "$OS" in
    Darwin)
        ensure_command gmake make
        MAKE=gmake

        if [[ ! -r /opt/homebrew/etc/profile.d/bash_completion.sh ]]; then
            install_package bash-completion@2 || true
        fi
        ;;
    Linux)
        ensure_command make
        MAKE=make

        if [[ ! -r /usr/share/bash-completion/bash_completion ]]; then
            install_package bash-completion || true
        fi
        ;;
    *)
        exit 0
        ;;
esac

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

    printf 'ble.sh installation complete.\n'
fi
