# Interactive environment. PATH and asdf setup live in ~/.zshenv so they are
# also available to non-interactive SSH commands such as Herdr's remote server
# launcher.

export EDITOR=nvim
export VISUAL=nvim
export PAGER=less
export LESS='-R -F -X'

# starship reads this instead of guessing at $XDG_CONFIG_HOME.
export STARSHIP_CONFIG="$HOME/.config/starship.toml"

# Marks this machine as "away" in the shared starship prompt: a filled mauve
# badge on line one. The laptop does not set it and keeps the quiet stibi@host
# prompt. See the header of starship.toml.
export PROMPT_BADGE_VM=zase-prace

# bat's theme is NOT pinned here. Its default is `--theme=auto`, which queries
# the terminal itself; setting BAT_THEME would override that and leave it dark
# on a light terminal. 15-appearance.zsh sets BAT_THEME_DARK/BAT_THEME_LIGHT
# instead, which is what auto chooses between.
