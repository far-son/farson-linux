# Farson Linux Zsh configuration
if command -v starship >/dev/null 2>&1; then
    export STARSHIP_CONFIG="$HOME/.config/starship.toml"
    eval "$(starship init zsh)"
else
    PROMPT='%n@%m~~%# '
fi
