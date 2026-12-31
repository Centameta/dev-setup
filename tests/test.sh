#!/usr/bin/env bash
# Runs the whole setup on this machine: first run, second run, a new project, undo.
# Meant for a throwaway machine such as a CI runner. It changes real settings.
# shellcheck disable=SC2016,SC2329  # quoted code runs in a new shell; helpers are passed to check
set -euo pipefail
[ "${CI:-}" = true ] || {
  echo "only run this on a throwaway machine, with CI=true" >&2
  exit 1
}

repo="$(cd "$(dirname "$0")/.." && pwd -P)"
cd "$repo"
case "$(uname -s)" in
  Darwin) os=macos rc=.zshrc ;;
  Linux) os=linux rc=.zshrc ;;
  *) os=windows rc=.bashrc ;;
esac

failed=0
check() {
  local name="$1"
  shift
  if "$@" >/tmp/dev-setup-check 2>&1; then
    echo "ok    $name"
  else
    echo "FAIL  $name"
    sed 's/^/      /' /tmp/dev-setup-check
    failed=1
  fi
}
same() {
  if [ "$1" != "$2" ]; then
    printf 'expected: %s\ngot:      %s\n' "$2" "$1"
    return 1
  fi
}
settings() {
  local file
  for file in .zshenv .zprofile .zshrc .bash_profile .bashrc .gitconfig .ssh/config \
    .config/git/ignore .config/zellij/config.kdl AppData/Roaming/Zellij/config/config.kdl \
    AppData/Roaming/Code/User/settings.json \
    "Library/Application Support/Code/User/settings.json"; do
    if [ -e "$HOME/$file" ]; then echo "$file $(cksum <"$HOME/$file")"; else echo "$file missing"; fi
  done
}
windows_path() {
  powershell.exe -NoProfile -Command "[Environment]::GetEnvironmentVariable('Path', '$1')" | tr -d '\r\n'
}
# A new terminal, with nothing left over from this one.
in_shell() {
  if [ "$os" = windows ]; then
    PATH="$(cygpath -p "$(windows_path Machine);$(windows_path User)")" \
      "$(cygpath "$PROGRAMFILES")/Git/bin/bash.exe" -lic "$1"
  else
    env -i HOME="$HOME" USER="$(id -un)" TERM=xterm-256color PATH=/usr/bin:/bin zsh -lic "$1"
  fi
}
login_shell() {
  case "$os" in
    windows) windows_path User ;;
    macos) dscl . -read "/Users/$(id -un)" UserShell ;;
    *) getent passwd "$(id -un)" ;;
  esac
}

# Settings that somebody already has, to check they come back.
echo 'export OLD_SETTING=1' >>"$HOME/$rc"
git config --global user.name "Test Person"
git config --global pull.ff true
before="$(settings)"
shell_before="$(login_shell)"

./setup preview
check "preview changes nothing" same "$(settings)" "$before"

./setup --yes "$@"
check "tools work in a new terminal" in_shell 'set -e; for t in mise starship zellij fzf rg fd jq gh uv copier prek betterleaks node python cargo; do command -v $t; $t --version >/dev/null; done'
check "tools come from this setup" in_shell '[[ "$(command -v node)" == *mise* && "$(node --version)" == v26* ]]'
check "aliases work" in_shell '[[ "$(alias gl)" == *--graph* ]]'
[ "$os" = windows ] || check "plugins are loaded" in_shell '(( $+functions[_zsh_autosuggest_start] )) && (( $+functions[_zsh_highlight] ))'
check "prompt shows the folder" in_shell 'cd ~/.config && starship prompt | grep -q config'
check "prompt hides the machine name here" in_shell '! starship prompt | grep -q "$(uname -n)"'
check "prompt shows the machine name over SSH" in_shell 'SSH_CONNECTION="a b c d" starship prompt | grep -q "$(uname -n)"'
check "Zellij accepts its settings" in_shell 'out="$(zellij setup --check)"; echo "$out"; ! grep -qi "error" <<<"$out" && grep -q "Well defined" <<<"$out"'
check "old shell lines are set aside" in_shell "[ -z \"\${OLD_SETTING:-}\" ] && grep -q OLD_SETTING ~/.local/share/dev-setup/previous/$rc"
check "your own Git settings win" same "$(git config --global --includes pull.ff)" true
check "shared Git settings apply" same "$(git config --global --includes fetch.prune)" true
check "Git accepts the SSH settings" ssh -G example.com

after="$(settings)"
echo 'export ADDED_LATER=1' >>"$HOME/$rc"
with_line="$(settings)"
second="$(./setup --yes "$@" 2>&1)" || {
  echo "$second"
  exit 1
}
check "a second run changes nothing" same "$(settings)" "$with_line"
check "lines added later stay" grep -q ADDED_LATER "$HOME/$rc"
[ "$after" != "$before" ] || {
  echo "FAIL  the setup changed no settings"
  failed=1
}

project=/tmp/dev-setup-project
rm -rf /tmp/dev-setup-project
for language in none python rust cpp node; do
  check "a new $language project passes its own checks" in_shell "
    set -e
    copier copy --defaults --vcs-ref HEAD -d language=$language '$repo' $project/$language
    cd $project/$language
    git init -q && git add . && mise trust -q && mise install -q && mise run check"
done
check "a secret can't be committed" in_shell "
  cd $project/none && prek install -q && git config user.email t@example.com
  printf 'key = \"%s%s\"\n' ghp_ 'A7bC9dE2fG4hI6jK8lM0nO1pQ3rS5tU7vW9x' > leak.txt
  git add leak.txt; ! git commit -qm leak"

./setup undo --yes
check "undo puts every settings file back" same "$(settings)" "$before"
check "undo puts the login shell and Path back" same "$(login_shell)" "$shell_before"
check "undo removes the Zellij app" test ! -e "$HOME/Applications/Zellij.app"
check "undo removes the shared settings" test ! -e "$HOME/.config/dev-setup/shell.zsh"

exit "$failed"
