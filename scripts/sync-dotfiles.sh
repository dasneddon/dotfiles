#!/usr/bin/env bash

set -euo pipefail

REPO="$HOME/dotfiles"
DEST="$HOME"
OSH_DIR="${OSH:-$HOME/.oh-my-bash}"

# Verify Git repository
if ! git -C "$REPO" rev-parse --is-inside-work-tree \
    >/dev/null 2>&1; then
    echo "Dotfiles repository not found" >&2
    exit 1
fi

# Pull latest changes without interactive authentication
GIT_TERMINAL_PROMPT=0 git -C "$REPO" pull --ff-only

# Repair Oh My Bash installations without Git metadata
if [[ -e "$OSH_DIR" && ! -e "$OSH_DIR/.git" ]]; then
    BACKUP="${OSH_DIR}.backup.$(date +%Y%m%d-%H%M%S)"
    mv "$OSH_DIR" "$BACKUP"
    echo "Backed up existing Oh My Bash to $BACKUP"
fi

# Install Oh My Bash from upstream
if [[ ! -e "$OSH_DIR" ]]; then
    git clone "$OSH_URL" "$OSH_DIR"
    echo "Installed Oh My Bash"
fi

# Create ~/.vim/swap
if [[ ! -d "$HOME/.vim/swap" ]]; then
    mkdir -p "$HOME/.vim/swap"
    echo "Created vim swap directory"
fi

# Force-overwrite existing configuration files

rsync -aI \
    --exclude='/.git/' \
    --exclude='/.github/' \
    --exclude='/scripts/' \
    --exclude='/README*' \
    --exclude='/LICENSE' \
    --exclude='/.gitignore' \
    --exclude='/oh-my-bash/' \
    --exclude='/.gitmodules' \
    "$REPO/" "$DEST/"

# Ensure interactive shell enhancements are installed
if [[ -f "$REPO/scripts/install-shell-tools.sh" ]]; then
    bash "$REPO/scripts/install-shell-tools.sh" ||
        printf 'Shell tools installation incomplete.\n' >&2
fi
