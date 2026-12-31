#!/usr/bin/env bash
# Runs the whole setup on this machine: first run, second run, a new project, undo.
# Meant for a throwaway machine such as a CI runner. It changes real settings.
# shellcheck disable=SC2016,SC2329  # quoted code runs in zsh; helpers are passed to check
set -euo pipefail
[ "${CI:-}" = true ] || {
  echo "only run this on a throwaway machine, with CI=true" >&2; exit 1
}

repo="$(cd "$(dirname "$0")/.." && pwd -P)"
cd "$repo"
failed=0
check() {
  local name="$1"
  shift
  if "$@" >/tmp/dev-setup-check 2>&1; then echo "ok    $name"; else
    echo "FAIL  $name"
    sed 's/^/      /' /tmp/dev-setup-check
    failed=1
  fi
}
same() { [ "$1" = "$2" ] || {
  printf 'expected: %s\ngot:      %s\n' "$2" "$1"; return 1
}; }
settings() {
  (cd "$HOME" && for f in .zshenv .zprofile .zshrc .gitconfig .ssh/config .config/git/ignore .config/zellij/config.kdl "Library/Application Support/Code/User/settings.json"; do
    if [ -e "$f" ]; then echo "$f $(cksum <"$f")"; else echo "$f missing"; fi
  done)
}
in_zsh() { env -i HOME="$HOME" USER="$(id -un)" TERM=xterm-256color PATH=/usr/bin:/bin zsh -lic "$1"; }

# Settings that somebody already has, to check they come back.
echo 'export OLD_SETTING=1' >>"$HOME/.zshrc"
git config --global user.name "Test Person"
git config --global pull.ff true
before="$(settings)"
login_shell() {
  if [ "$(uname)" = Darwin ]; then dscl . -read "/Users/$(id -un)" UserShell; else getent passwd "$(id -un)"; fi
}
shell_before="$(login_shell)"

./setup preview
check "preview changes nothing" same "$(settings)" "$before"

./setup --yes "$@"
check "tools work in a new zsh" in_zsh 'set -e; for t in mise starship zellij fzf rg fd jq gh uv copier prek betterleaks node python3 cargo; do command -v $t; $t --version >/dev/null; done'
check "tools come from this setup" in_zsh '[[ "$(command -v node)" == *mise* && "$(node --version)" == v26* ]]'
check "aliases work" in_zsh '[[ "$(alias gl)" == *--graph* ]]'
check "plugins are loaded" in_zsh '(( $+functions[_zsh_autosuggest_start] )) && (( $+functions[_zsh_highlight] ))'
check "prompt shows the folder" in_zsh 'cd /usr && starship prompt | grep -q usr'
check "prompt hides the machine name here" in_zsh '! starship prompt | grep -q "$(hostname -s)"'
check "prompt shows the machine name over SSH" in_zsh 'SSH_CONNECTION="a b c d" starship prompt | grep -q "$(hostname -s)"'
check "Zellij accepts its settings" in_zsh 'out="$(zellij setup --check)"; echo "$out"; ! grep -qi "error" <<<"$out" && grep -q "Well defined" <<<"$out"'
check "old zsh lines are set aside" in_zsh '[[ -z "${OLD_SETTING:-}" ]] && grep -q OLD_SETTING ~/.local/share/dev-setup/previous/.zshrc'
check "your own Git settings win" same "$(git config --global --includes pull.ff)" true
check "shared Git settings apply" same "$(git config --global --includes fetch.prune)" true
check "Git accepts the SSH settings" ssh -G example.com

after="$(settings)"
echo 'export ADDED_LATER=1' >>"$HOME/.zshrc"
with_line="$(settings)"
second="$(./setup --yes "$@" 2>&1)" || {
  echo "$second"; exit 1
}
check "a second run changes nothing" same "$(settings)" "$with_line"
check "lines added later stay" grep -q ADDED_LATER "$HOME/.zshrc"
[ "$after" != "$before" ] || {
  echo "FAIL  the setup changed no settings"
  failed=1
}

project=/tmp/dev-setup-project
rm -rf /tmp/dev-setup-project
for language in none python rust cpp node; do
  check "a new $language project passes its own checks" in_zsh "
    set -e
    copier copy --defaults --vcs-ref HEAD -d language=$language '$repo' $project/$language
    cd $project/$language
    git init -q && git add . && mise trust -q && mise install -q && mise run check"
done
check "a secret can't be committed" in_zsh "
  cd $project/none && prek install -q && git config user.email t@example.com
  printf 'key = \"%s%s\"\n' ghp_ 'A7bC9dE2fG4hI6jK8lM0nO1pQ3rS5tU7vW9x' > leak.txt
  git add leak.txt; ! git commit -qm leak"

./setup undo --yes
check "undo puts every settings file back" same "$(settings)" "$before"
check "undo puts the login shell back" same "$(login_shell)" "$shell_before"
check "undo removes the Zellij app" test ! -e "$HOME/Applications/Zellij.app"
check "undo removes the shared settings" test ! -e "$HOME/.config/dev-setup/shell.zsh"

exit "$failed"
