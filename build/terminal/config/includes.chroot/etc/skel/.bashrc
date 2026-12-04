# Farson Linux Bash configuration
case "$EUID" in
  0) PS1='\[\e[1;31m\]\u@\h\[\e[0m\]~~# ' ;;
  *) PS1='\[\e[1;36m\]\u@\h\[\e[0m\]~~$ ' ;;
esac
if [ -f "$HOME/.bashrc.local" ]; then . "$HOME/.bashrc.local"; fi
