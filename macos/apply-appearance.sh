#!/usr/bin/env bash
# Sync app config files to the current macOS appearance (light/dark).
# Idempotent: only acts when the mode has actually changed since last run.

set -euo pipefail

if defaults read -g AppleInterfaceStyle 2>/dev/null | grep -q Dark; then
    mode=dark
else
    mode=light
fi

# --- sofka skin ---
# sofka's own dark/light auto-detection falls back to the dark skin on this Mac
# even though Ghostty answers the OSC 11 query (sofka 0.31.8). It has no env
# var for the skin, but merges drop-ins from conf.d/ over the stowed
# config.toml, so pin the skin there. ~/.config/sofka is a real directory
# (only config.toml is a symlink), so this file stays out of the dotfiles repo.
# Before the change guard below on purpose: comparing a few bytes is cheap and
# means the file is (re)created on the next run without waiting for a toggle.
# Running sofka sessions keep their skin; `:reload` or a restart picks it up.
if [[ -d "$HOME/.config/sofka" ]]; then
    [[ "$mode" == dark ]] && sofka_skin=catppuccin-mocha || sofka_skin=catppuccin-latte
    sofka_dropin="$HOME/.config/sofka/conf.d/90-appearance.toml"
    sofka_want=$(printf '# Written by dotfiles macos/apply-appearance.sh; do not edit.\n[skin]\nname = "%s"\n' "$sofka_skin")
    if [[ "$(cat "$sofka_dropin" 2>/dev/null)" != "$sofka_want" ]]; then
        mkdir -p "$(dirname "$sofka_dropin")"
        printf '%s\n' "$sofka_want" > "$sofka_dropin"
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] sofka skin=$sofka_skin"
    fi
fi

state_file="$HOME/.cache/appearance-watcher.last"
mkdir -p "$(dirname "$state_file")"
last_mode=$(cat "$state_file" 2>/dev/null || echo "")

if [[ "$mode" == "$last_mode" ]]; then
    exit 0
fi
echo "$mode" > "$state_file"

ts=$(date '+%Y-%m-%d %H:%M:%S')
echo "[$ts] appearance=$mode (was: ${last_mode:-unknown})"

# --- k9s skin ---
# Handled by K9S_SKIN env var in zsh/.zshrc.d/appearance.zsh; nothing to do here.
# New shells will pick up the right skin; restart k9s itself to see it.

# --- kubecolor preset ---
kube_color="$HOME/.kube/color.yaml"
if [[ -f "$kube_color" ]]; then
    if [[ "$mode" == dark ]]; then
        sed -i '' -E "s/^preset:[[:space:]]+light[[:space:]]*$/preset: dark/" "$kube_color"
    else
        sed -i '' -E "s/^preset:[[:space:]]+dark[[:space:]]*$/preset: light/" "$kube_color"
    fi
fi

# --- tmux: re-source so the if-shell flavor check re-evaluates ---
if command -v tmux >/dev/null 2>&1 && tmux list-sessions >/dev/null 2>&1; then
    tmux source-file "$HOME/.tmux.conf" || true
fi
