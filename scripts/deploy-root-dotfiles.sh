#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 David Sneddon

set -euo pipefail

# Require explicit privileged execution
if (( EUID != 0 )); then
    printf 'Error: Run this script using sudo.\n' >&2
    exit 1
fi

if [[ "$(uname -s)" != "Linux" ]]; then
    printf 'Error: This script requires Linux.\n' >&2
    exit 1
fi

# Locate repository relative to this script
REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
DEST="/root"
SOURCE_HOME="$(dirname "$REPO")"

# Verify dependencies
for cmd in rsync install; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        printf 'Error: %s is required.\n' "$cmd" >&2
        exit 1
    fi
done

# Locate Oh My Bash
if [[ -f "$REPO/.oh-my-bash/oh-my-bash.sh" ]]; then
    OMB="$REPO/.oh-my-bash"
elif [[ -f "$REPO/oh-my-bash/oh-my-bash.sh" ]]; then
    OMB="$REPO/oh-my-bash"
elif [[ -f "$SOURCE_HOME/.oh-my-bash/oh-my-bash.sh" ]]; then
    OMB="$SOURCE_HOME/.oh-my-bash"
else
    printf 'Error: Oh My Bash installation not found.\n' >&2
    exit 1
fi

# Validate shell configuration
bash -n "$REPO/.bashrc"
bash -n "$REPO/.bash_profile"
sh -n "$REPO/.profile"

printf 'Source:      %s\n' "$REPO"
printf 'Destination: %s\n' "$DEST"
printf 'Oh My Bash:  %s\n' "$OMB"

read -r -p "Deploy reviewed dotfiles to root? Type 'yes': " CONFIRM

case "$CONFIRM" in
    [Yy][Ee][Ss]) ;;
    *)
        printf 'Deployment aborted.\n'
        exit 1
        ;;
esac

# Back up existing individual configuration files
BACKUP="$(mktemp -d "$DEST/.dotfiles-backup-XXXXXXXX")"
chmod 700 "$BACKUP"

# Deploy individual configuration files
FILES=(
    .bashrc
    .bash_profile
    .profile
    .vimrc
    .blerc
    .dircolors
)

for file in "${FILES[@]}"; do
    if [[ -f "$REPO/$file" ]]; then
        if [[ -e "$DEST/$file" ]]; then
            cp -a -- "$DEST/$file" "$BACKUP/"
        fi

        install -o root -g root -m 600 \
            "$REPO/$file" "$DEST/$file"

        printf 'Deployed %s\n' "$file"
    fi
done

# Common rsync options
RSYNC_OPTIONS=(
    -a
    --safe-links
    --chown=root:root
    --chmod=go-w
    --exclude=.git
)

# Deploy Oh My Bash without Git metadata
install -d -m 700 "$DEST/.oh-my-bash"

rsync "${RSYNC_OPTIONS[@]}" \
    "$OMB/" "$DEST/.oh-my-bash/"

# Deploy custom themes and application configurations
DIRECTORIES=(
    .oh-my-bash-custom
    .config/fastfetch
)

for dir in "${DIRECTORIES[@]}"; do
    if [[ -d "$REPO/$dir" ]]; then
        install -d -m 700 "$DEST/$dir"

        rsync "${RSYNC_OPTIONS[@]}" \
            "$REPO/$dir/" "$DEST/$dir/"

        printf 'Deployed %s\n' "$dir"
    fi
done

# Create supporting directories
install -d -m 700 \
    "$DEST/.vim/swap" \
    "$DEST/.local/bin"

printf '\nRoot dotfiles deployed successfully.\n'
printf 'Configuration backup: %s\n' "$BACKUP"
printf 'Automatic Git synchronization was not configured.\n'
printf 'Use sudo -i to open a fresh root shell.\n'
