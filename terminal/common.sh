# shellcheck shell=bash
# Read by zsh (macOS, Ubuntu) and bash (Windows). Keep it to what both understand.
# Replaced on every run of ./setup, so don't edit this copy. Your own lines go in
# ~/.config/dev-setup/local.sh, which is read last.

if [ -n "${ZSH_VERSION:-}" ]; then this_shell=zsh; else this_shell=bash; fi

command -v mise >/dev/null && eval "$(mise activate "$this_shell")"

alias ll='ls -lh'
alias la='ls -lAh'
alias gs='git status --short --branch'
alias ga='git add'
alias gc='git commit'
alias gd='git diff'
alias gl='git log --oneline --graph -20'
alias gp='git push'
alias gu='git pull'

# mkcd <folder>: make a folder and go into it.
mkcd() { mkdir -p -- "$1" && cd -- "$1" || return; }

# new-project <folder>: start a project from the shared starter.
new-project() {
  [ -n "${1:-}" ] || {
    echo 'usage: new-project <folder>'
    return 1
  }
  copier copy "$(cat "$HOME/.config/dev-setup/source")" "$1" && cd -- "$1" || return
  [ -d .git ] || git init -q
  prek install
}

# Ctrl+R searches history, Ctrl+T finds files. Only where there is a real terminal.
[ -t 0 ] && command -v fzf >/dev/null && eval "$(fzf "--$this_shell")"

export STARSHIP_CONFIG="$HOME/.config/dev-setup/starship.toml"
command -v starship >/dev/null && eval "$(starship init "$this_shell" --print-full-init)"
unset this_shell
