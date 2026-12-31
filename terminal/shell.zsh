# Shared zsh setup. Replaced on every run of ./setup, so don't edit this copy.
# Your own lines go in ~/.config/dev-setup/local.zsh, which is read last.

source "$HOME/.config/dev-setup/path.zsh"
command -v mise >/dev/null && eval "$(mise activate zsh)"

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

# Short commands: the shared ones from aliases.txt, then the ones that differ by system.
while read -r name command; do
  [[ -n "$command" && "$name" != '#' ]] && alias "$name=$command"
done <"$HOME/.config/dev-setup/aliases.txt"
unset name command
alias ll='ls -lh'
alias la='ls -lAh'
mkcd() { mkdir -p -- "$1" && cd -- "$1"; }

# new-project <folder>: start a project from the shared starter.
new-project() {
  [[ -n "$1" ]] || { echo 'usage: new-project <folder>'; return 1; }
  copier copy "$(<"$HOME/.config/dev-setup/source")" "$1" && cd -- "$1" || return
  [[ -d .git ]] || git init -q
  prek install
}

# Ctrl+R searches history, Ctrl+T finds files.
[[ -o zle ]] && command -v fzf >/dev/null && source <(fzf --zsh)

export STARSHIP_CONFIG="$HOME/.config/dev-setup/starship.toml"
command -v starship >/dev/null && eval "$(starship init zsh)"

# Grey suggestions while typing (Right arrow accepts) and coloured commands.
for plugin in zsh-autosuggestions zsh-syntax-highlighting; do
  plugin="$HOME/.local/share/dev-setup/$plugin/$plugin.zsh"
  [[ -r "$plugin" ]] && source "$plugin"
done
unset plugin

[[ -r "$HOME/.config/dev-setup/local.zsh" ]] && source "$HOME/.config/dev-setup/local.zsh"
true
