# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 David Sneddon
# .bash_profile -*- mode: sh -*-

# macOS-specific configuration
if [[ "$(uname -s)" == "Darwin" ]]; then

    # Initialize Homebrew
    if command -v brew >/dev/null 2>&1; then
        eval "$(brew shellenv)"
    elif [[ -x /opt/homebrew/bin/brew ]]; then
        eval "$(/opt/homebrew/bin/brew shellenv)"
    elif [[ -x /usr/local/bin/brew ]]; then
        eval "$(/usr/local/bin/brew shellenv)"
    fi

    export BASH_SILENCE_DEPRECATION_WARNING=1
    export ANT_HOME="$HOME/.local/ant"

    # macOS-specific binary directories
    for dir in "$HOME/.local/tmux/bin" "$ANT_HOME/bin"; do
        [[ -d "$dir" ]] || continue

        case ":$PATH:" in
            *":$dir:"*) ;;
            *) PATH="$dir:$PATH" ;;
        esac
    done

    unset dir
    export PATH
fi

# Load common configuration on both Linux and macOS
if [[ -f "$HOME/.profile" ]]; then
    source "$HOME/.profile"
fi
