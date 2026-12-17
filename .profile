# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 David Sneddon

# Include user's private bin directory
if [ -d "$HOME/bin" ]; then
    case ":$PATH:" in
        *":$HOME/bin:"*) ;;
        *) PATH="$HOME/bin:$PATH" ;;
    esac
fi

# Include user's local bin directory
if [ -d "$HOME/.local/bin" ]; then
    case ":$PATH:" in
        *":$HOME/.local/bin:"*) ;;
        *) PATH="$HOME/.local/bin:$PATH" ;;
    esac
fi

# Include Go binaries
case ":$PATH:" in
    *:/usr/local/go/bin:*) ;;
    *) PATH="$PATH:/usr/local/go/bin" ;;
esac

export PATH
# Synchronize dotfiles on interactive Bash login
case $- in
    *i*)
        if [ -n "${BASH_VERSION:-}" ] && [ "$(id -u)" -ne 0 ]; then
            if [ "${DOTFILES_RELOADED:-0}" = 1 ]; then
                unset DOTFILES_RELOADED
            elif [ -f "$HOME/dotfiles/scripts/sync-dotfiles.sh" ]; then
                if "$BASH" "$HOME/dotfiles/scripts/sync-dotfiles.sh"; then
                    :
                else
                    case $? in
                        100)
                            printf 'Reloading Bash configuration...\n'
                            export DOTFILES_RELOADED=1
                            exec "$BASH" -il
                            ;;
                        *)
                            printf 'Dotfiles synchronization failed.\n' >&2
                            ;;
                    esac
                fi
            fi
        fi
        ;;
esac

# Include .bashrc when running Bash
if [ -n "${BASH_VERSION:-}" ]; then
    if [ -f "$HOME/.bashrc" ]; then
        . "$HOME/.bashrc"
    fi
fi
