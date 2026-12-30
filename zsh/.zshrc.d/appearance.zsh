# Export env vars driven by current macOS appearance.
# Re-evaluated on every shell startup; existing shells stay on the value they
# had when they were launched. Open a new shell after toggling appearance.

if defaults read -g AppleInterfaceStyle 2>/dev/null | grep -q Dark; then
    _appearance_flavour=mocha
else
    _appearance_flavour=latte
fi

export K9S_SKIN="catppuccin-${_appearance_flavour}"

# --- starship ------------------------------------------------------------
# The shared starship.toml hard-codes `palette = "catppuccin_mocha"`, and
# starship has no env override for the palette. Without this, light mode keeps
# Mocha's pale colours (teal #94e2d5 for stibi@host) on a light background.
#
# Same approach as zase-prace's zshrc.d/15-appearance.zsh: derive a copy with
# the `palette =` line rewritten, regenerated only when the source is newer.
# .zshrc exports STARSHIP_CONFIG before this fragment runs; this overrides it.
() {
    local src="$HOME/.config/starship.toml"
    local gen="${XDG_CACHE_HOME:-$HOME/.cache}/starship/${_appearance_flavour}.toml"
    [[ -r $src ]] || return
    if [[ ! -f $gen || $src -nt $gen ]]; then
        mkdir -p "${gen:h}"
        sed "s/^palette = .*/palette = \"catppuccin_${_appearance_flavour}\"/" "$src" >| "$gen"
    fi
    export STARSHIP_CONFIG="$gen"
}

unset _appearance_flavour
