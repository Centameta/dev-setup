# zsh on macOS and Ubuntu. What it shares with bash on Windows is in common.sh.
# Replaced on every run of ./setup, so don't edit this copy.

source "$HOME/.config/dev-setup/path.zsh"

# History: long, shared between terminals, without repeats.
# Start a command with a space to keep it out of the history.
HISTFILE="$HOME/.zsh_history"
HISTSIZE=100000
SAVEHIST=100000
setopt SHARE_HISTORY HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE HIST_REDUCE_BLANKS

setopt AUTO_CD INTERACTIVE_COMMENTS NO_BEEP

# Tab completion with a menu that ignores upper and lower case.
autoload -Uz compinit && compinit -i
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'

# Up and Down search for commands that start with what is typed.
bindkey -e
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search '^[OA' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search '^[OB' down-line-or-beginning-search

source "$HOME/.config/dev-setup/common.sh"

# Grey suggestions while typing (Right arrow accepts) and coloured commands.
for plugin in zsh-autosuggestions zsh-syntax-highlighting; do
  plugin="$HOME/.local/share/dev-setup/$plugin/$plugin.zsh"
  [[ -r "$plugin" ]] && source "$plugin"
done
unset plugin

[[ -r "$HOME/.config/dev-setup/local.sh" ]] && source "$HOME/.config/dev-setup/local.sh"
true
