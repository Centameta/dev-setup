# shellcheck shell=bash disable=SC1091,SC2016
# Git Bash on Windows. What it shares with zsh is in common.sh.
# Replaced on every run of ./setup, so don't edit this copy.

[[ $- == *i* ]] || return 0

# History: long, saved after every command, without repeats.
# Start a command with a space to keep it out of the history.
HISTSIZE=100000
HISTFILESIZE=100000
HISTCONTROL=ignorespace:erasedups
PROMPT_COMMAND='history -a; quick_timer'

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

# Programs you installed with "cargo install". mise adds only Rust itself.
if [[ -d "$HOME/.cargo/bin" && ":$PATH:" != *":$HOME/.cargo/bin:"* ]]; then PATH="$PATH:$HOME/.cargo/bin"; fi

source "$HOME/.config/dev-setup/common.sh"

# Starting a program is slow on Windows, so each prompt starts as few as possible.
# mise looks for a project's tools when you change folder, not at every prompt.
_mise_hook_prompt_command() { :; }
# bash keeps the time of each command. Starship only works it out, and shows it,
# for commands that took 3 seconds or more (min_time in starship.toml).
# Older Git Bashes, before bash 5, can't do this and use Starship's own way.
if ((BASH_VERSINFO[0] >= 5)); then
  PS0='${STARSHIP_START_TIME:$((STARSHIP_START_TIME = ${EPOCHREALTIME/[.,]/} / 1000, 0)):0}'
fi
quick_timer() {
  ((BASH_VERSINFO[0] >= 5)) || return 0
  local now=$((${EPOCHREALTIME/[.,]/} / 1000))
  if ((now - ${STARSHIP_START_TIME:-0} < 3000)); then STARSHIP_START_TIME=; fi
}

if [[ -r "$HOME/.config/dev-setup/local.sh" ]]; then source "$HOME/.config/dev-setup/local.sh"; fi
