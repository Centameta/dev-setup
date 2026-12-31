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
    .config/git/ignore .config/mise/mise.lock .config/zellij/config.kdl .config/Code/User/settings.json AppData/Roaming/Zellij/config/config.kdl \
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
    # Apps such as VS Code add their own folders and stay installed, so look for ours only.
    windows) windows_path User | grep -oE '\.local\\bin|mise\\shims' || true ;;
    macos) dscl . -read "/Users/$(id -un)" UserShell ;;
    *) getent passwd "$(id -un)" ;;
  esac
}

machine="$(uname -n)"
machine="${machine%%.*}"

# Settings that somebody already has, to check they come back.
echo 'export OLD_SETTING=1' >>"$HOME/$rc"
git config --global user.name "Test Person"
git config --global pull.ff true
case "$os" in
  macos) code_settings="$HOME/Library/Application Support/Code/User/settings.json" ;;
  linux) code_settings="$HOME/.config/Code/User/settings.json" ;;
  windows) code_settings="$HOME/AppData/Roaming/Code/User/settings.json" ;;
esac
mkdir -p "$(dirname "$code_settings")"
printf '{\n  // a comment\n  "files.eol": "auto",\n  "editor.fontSize": 17\n}\n' >"$code_settings"
before="$(settings)"
shell_before="$(login_shell)"

git remote set-url origin https://someone@github.com/Centameta/dev-setup.git
if [ "$os" != windows ]; then
  # Files kept elsewhere and linked, as many people do.
  mv "$HOME/$rc" /tmp/linked-rc
  ln -s /tmp/linked-rc "$HOME/$rc"
  before="$(settings)"
fi

./setup preview
check "preview changes nothing" same "$(settings)" "$before"

./setup --yes "$@"
check "tools work in a new terminal" in_shell 'set -e; for t in mise starship zellij fzf rg fd jq gh uv copier prek betterleaks node python cargo; do command -v $t; $t --version >/dev/null; done'
check "tools come from this setup" in_shell '[[ "$(command -v node)" == *mise* && "$(node --version)" == v26* ]]'
check "no tool is missing" in_shell 'cd && out="$(mise ls --missing 2>&1)" && echo "$out" && [ -z "$out" ]'
check "aliases work" in_shell '[[ "$(alias gl)" == *--graph* ]]'
[ "$os" = windows ] || check "plugins are loaded" in_shell '(( $+functions[_zsh_autosuggest_start] )) && (( $+functions[_zsh_highlight] ))'
check "prompt shows the folder" in_shell 'cd ~/.config && starship prompt | grep -q config'
check "prompt hides the machine name here" in_shell "machine=$machine; "'! starship prompt | grep -q "$machine"'
check "prompt shows the machine name over SSH" in_shell "machine=$machine; "'SSH_CONNECTION="a b c d" starship prompt | grep -q "$machine"'
check "Zellij accepts its settings" in_shell 'out="$(zellij setup --check)"; echo "$out"; ! grep -qi "error" <<<"$out" && grep -q "Well defined" <<<"$out"'
check "Zellij asks nothing on its first start" in_shell '
  export ZELLIJ_DESKTOP_INTEGRATION=on
  zellij attach --create-background first
  sleep 5
  out="$(zellij --session first action dump-layout)"
  zellij kill-session first
  echo "$out"
  grep -q "^layout" <<<"$out" && ! grep -q is_setup_wizard <<<"$out"'
check "a Zellij pane opens the right shell" in_shell '
  out="$HOME/dev-setup-pane"
  zellij attach --create-background test
  for i in 1 2 3 4 5 6; do
    sleep 2
    zellij --session test action write-chars --pane-id terminal_0 "echo \"\${ZSH_VERSION:+zsh}\${BASH_VERSION:+bash} \$STARSHIP_SHELL\" >~/dev-setup-pane"
    zellij --session test action write --pane-id terminal_0 13
    sleep 1
    [ -s "$out" ] && break
  done
  cat "$out"
  zellij kill-session test
  if [ -n "${ZSH_VERSION:-}" ]; then shell=zsh; else shell=bash; fi
  grep -qx "$shell $shell" "$out" && rm "$out"'
check "old shell lines are set aside" in_shell "[ -z \"\${OLD_SETTING:-}\" ] && grep -q OLD_SETTING ~/.local/share/dev-setup/previous/$rc"
if [ "$os" != linux ] || [ -n "${DISPLAY:-}" ]; then
  check "your own VS Code settings stay" grep -q 'a comment' "$code_settings"
  check "your own VS Code choices win" grep -q '"files.eol": "auto"' "$code_settings"
  check "VS Code's terminal gets the shared font" grep -q 'terminal.integrated.fontFamily.*JetBrainsMono' "$code_settings"
  check "VS Code's terminal and Zellij use the same colors" same \
    "$(grep -oE '"terminal[^"]*": "#[0-9a-f]{6}"' "$code_settings" | grep -oE '#[0-9a-f]{6}' | sort -u)" \
    "$(grep -oE '#[0-9a-f]{6}' "$repo/terminal/zellij.kdl" | sort -u)"
fi
check "your own Git settings win" same "$(git config --global --includes pull.ff)" true
check "shared Git settings apply" same "$(git config --global --includes fetch.prune)" true
check "Git accepts the SSH settings" ssh -G example.com

check "new projects don't learn a sign-in" bash -c '! grep -q @ "$HOME/.config/dev-setup/source"'

after="$(settings)"
echo 'export ADDED_LATER=1' >>"$HOME/$rc"
with_line="$(settings)"
# Zellij's own settings screen can rewrite its file. The next run puts ours back.
in_shell 'zellij setup --keybinding-preset default'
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
if [ "$os" != windows ]; then
  check "undo puts a linked file back as a link" test -L "$HOME/$rc"
fi
check "undo puts every settings file back" same "$(settings)" "$before"
check "undo puts the login shell and Path back" same "$(login_shell)" "$shell_before"
check "undo removes the Zellij app" test ! -e "$HOME/Applications/Zellij.app"
check "undo removes the shared settings" test ! -e "$HOME/.config/dev-setup/shell.zsh"

exit "$failed"
