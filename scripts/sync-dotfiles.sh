#!/usr/bin/env bash

set -euo pipefail

# Prevent privileged dotfiles synchronization
if (( EUID == 0 )); then
    printf 'Error: Dotfiles synchronization as root is prohibited.\n' >&2
    exit 1
fi

REPO="$HOME/dotfiles"
DEST="$HOME"
OSH_DIR="${OSH:-$HOME/.oh-my-bash}"
OSH_URL="https://github.com/ohmybash/oh-my-bash.git"
RELOAD_FLAG=false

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
    RELOAD_FLAG=true
fi

# Create ~/.vim/swap
if [[ ! -d "$HOME/.vim/swap" ]]; then
    mkdir -p "$HOME/.vim/swap"
    echo "Created vim swap directory"
fi

# Synchronize tracked configuration files
CHANGES=$(
    git -C "$REPO" ls-files -z -- \
        .bashrc \
        .bash_profile \
        .profile \
        .blerc \
        .zshrc \
        .p10k.zsh \
        .dircolors \
        .vimrc \
        .path.example \
        .oh-my-bash-custom/ \
        .config/fastfetch/ |
    rsync -aci --omit-dir-times \
        --from0 \
        --files-from=- \
        --out-format='%i %n' \
        "$REPO/" "$DEST/"
)

# Determine whether shell configuration has changed
if [[ -n "$CHANGES" ]]; then
    printf '%s\n' "$CHANGES"

    while IFS= read -r change; do
        item="${change:0:11}"
        file="${change:12}"

        # Ignore directory and metadata-only changes
        [[ "${item:1:1}" == f ||
           "${item:1:1}" == L ]] || continue

        [[ "${item:2:1}" == c ||
           "${item:3:1}" == s ||
           "${item:2:1}" == + ]] || continue

        case "$file" in
            .bashrc|.bash_profile|.profile|.blerc|\
            .zshrc|.p10k.zsh|.dircolors|\
            .oh-my-bash-custom/*)
                RELOAD_FLAG=true
                ;;
        esac
    done <<< "$CHANGES"
fi

# Ensure interactive shell enhancements are installed
if [[ -f "$REPO/scripts/install-shell-tools.sh" ]]; then
    if "$BASH" "$REPO/scripts/install-shell-tools.sh"; then
        :
    else
        case $? in
            100)
                RELOAD_FLAG=true
                ;;
            *)
                printf 'Shell tools installation incomplete.\n' >&2
                exit 1
                ;;
        esac
    fi
fi

if [[ "$RELOAD_FLAG" == true ]]; then
    exit 100
fi

exit 0
