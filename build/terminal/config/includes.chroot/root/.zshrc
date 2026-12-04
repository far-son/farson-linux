# Farson Linux root Zsh configuration
if command -v starship >/dev/null 2>&1; then
    export STARSHIP_CONFIG=/etc/farson/starship.toml
    eval "$(starship init zsh)"
else
    PROMPT='%n@%m~~# '
fi
