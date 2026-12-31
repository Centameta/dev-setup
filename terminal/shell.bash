# shellcheck shell=bash disable=SC1091
# Git Bash on Windows. What it shares with zsh is in common.sh.
# Replaced on every run of ./setup, so don't edit this copy.

[[ $- == *i* ]] || return 0

# History: long, saved after every command, without repeats.
# Start a command with a space to keep it out of the history.
HISTSIZE=100000
HISTFILESIZE=100000
HISTCONTROL=ignorespace:erasedups
PROMPT_COMMAND='history -a'

shopt -s histappend autocd checkwinsize

# Tab completion with a menu that ignores upper and lower case.
bind 'set bell-style none'
bind 'set completion-ignore-case on'
bind 'set show-all-if-ambiguous on'
bind 'set menu-complete-display-prefix on'
bind 'TAB: menu-complete'
bind '"\e[Z": menu-complete-backward'

# Up and Down search for commands that start with what is typed.
bind '"\e[A": history-search-backward'
bind '"\e[B": history-search-forward'

source "$HOME/.config/dev-setup/common.sh"

if [[ -r "$HOME/.config/dev-setup/local.sh" ]]; then source "$HOME/.config/dev-setup/local.sh"; fi
