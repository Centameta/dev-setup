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
  for file in .zshenv .zprofile .zshrc .bash_profile .bashrc .minttyrc .gitconfig .ssh/config \
    .config/git/ignore .config/mise/mise.lock .config/Code/User/settings.json \
    AppData/Roaming/Code/User/settings.json \
    "Library/Application Support/Code/User/settings.json"; do
    if [ -e "$HOME/$file" ]; then echo "$file $(cksum <"$HOME/$file")"; else echo "$file missing"; fi
  done
  # Ubuntu's terminal keeps its look in the desktop's settings.
  if command -v dconf >/dev/null; then echo "desktop $(dconf dump /org/gnome/ | cksum)"; fi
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
if [ "$os" = windows ]; then printf 'FontHeight=12\nScrollbackLines=4321\n' >"$HOME/.minttyrc"; fi
if command -v dconf >/dev/null; then
  profile="/org/gnome/terminal/legacy/profiles:/:$(gsettings get org.gnome.Terminal.ProfilesList default | tr -d "'")"
  dconf write "$profile/scrollback-lines" 4321
  dconf write "$profile/foreground-color" "'#123456'"
fi
before="$(settings)"
shell_before="$(login_shell)"

git remote set-url origin https://someone@github.com/Centameta/dev-setup.git
if [ "$os" != windows ]; then
  # Files kept elsewhere and linked, as many people do.
  mv "$HOME/$rc" /tmp/linked-rc
  ln -s /tmp/linked-rc "$HOME/$rc"
  before="$(settings)"
fi

# Installing Rex accepts its terms, so a test does that only when a person asks for
# it: gh workflow run test -f rex=true. Otherwise a stand-in says Rex is there.
if [ "${REAL_REX:-}" != true ]; then
  case "$os" in
    macos) mkdir -p "$HOME/Applications/Rex.app" ;;
    linux)
      mkdir -p "$HOME/.local/bin"
      printf '#!/bin/sh\necho stand-in\n' >"$HOME/.local/bin/rex"
      chmod +x "$HOME/.local/bin/rex"
      export PATH="$HOME/.local/bin:$PATH"
      ;;
  esac
  [ "$os" = windows ] || check "a Rex that is there stays" bash -c "./setup preview | grep -q 'keep the Rex you have'"
fi

./setup preview
check "preview changes nothing" same "$(settings)" "$before"

./setup --yes "$@"
check "tools work in a new terminal" in_shell 'set -e; for t in mise starship fzf rg fd jq gh uv copier prek betterleaks node python cargo; do command -v $t; $t --version >/dev/null; done'
check "tools come from this setup" in_shell '[[ "$(command -v node)" == *mise* && "$(node --version)" == v26* ]]'
check "no tool is missing" in_shell 'cd && out="$(mise ls --missing 2>&1)" && echo "$out" && [ -z "$out" ]'
check "aliases work" in_shell '[[ "$(alias gl)" == *--graph* ]]'
[ "$os" = windows ] || check "plugins are loaded" in_shell '(( $+functions[_zsh_autosuggest_start] )) && (( $+functions[_zsh_highlight] ))'
check "prompt shows the folder" in_shell 'cd ~/.config && starship prompt | grep -q config'
check "prompt hides the machine name here" in_shell "machine=$machine; "'! starship prompt | grep -q "$machine"'
check "prompt shows the machine name over SSH" in_shell "machine=$machine; "'SSH_CONNECTION="a b c d" starship prompt | grep -q "$machine"'
if [ "${REAL_REX:-}" = true ]; then
  case "$os" in
    macos) check "Rex is in your apps" test -d /Applications/Rex.app -o -d "$HOME/Applications/Rex.app" ;;
    linux)
      check "Rex is installed" in_shell 'rex version && ! rex -v 2>&1 | grep -qF "(R)?ex"'
      check "a Rex session opens zsh" in_shell '
        out="$HOME/dev-setup-pane"
        session="$(rex new test)"
        for i in 1 2 3 4 5 6; do
          sleep 2
          rex send "echo \"\${ZSH_VERSION:+zsh} \$STARSHIP_SHELL\" >~/dev-setup-pane" || true
          rex send-key enter || true
          sleep 1
          [ -s "$out" ] && break
        done
        cat "$out"
        rex kill "$session"
        grep -qx "zsh zsh" "$out" && rm "$out"'
      ;;
  esac
fi
check "old shell lines are set aside" in_shell "[ -z \"\${OLD_SETTING:-}\" ] && grep -q OLD_SETTING ~/.local/share/dev-setup/previous/$rc"
if [ "$os" != linux ] || [ -n "${DISPLAY:-}" ]; then
  check "your own VS Code settings stay" grep -q 'a comment' "$code_settings"
  check "your own VS Code choices win" grep -q '"files.eol": "auto"' "$code_settings"
  check "VS Code's terminal gets the shared font" grep -q 'terminal.integrated.fontFamily.*JetBrainsMono' "$code_settings"
  check "VS Code's terminal gets Rex's size and colors" bash -c 'grep -q "integrated.fontSize\": 13" "$1" && grep -q "\"terminal.background\": \"#0d1117\"" "$1"' _ "$code_settings"
fi
if [ "$os" = windows ]; then
  check "Git Bash's window gets Rex's colors" same \
    "$(sed -n '/mise:dev-setup/,$p' "$HOME/.minttyrc" | grep -oE '#[0-9a-f]{6}' | sort -u)" \
    "$(grep -oE '#[0-9a-f]{6}' "$repo/editor/terminal.json" | grep -v eff8ff | sort -u)"
  check "its other settings stay" grep -q 'ScrollbackLines=4321' "$HOME/.minttyrc"
  check "Windows knows the font by that name" bash -c 'powershell.exe -NoProfile -Command "
    Add-Type -AssemblyName System.Drawing
    (New-Object System.Drawing.Text.InstalledFontCollection).Families.Name" | tr -d "\r" | grep -qx "$1"' _ \
    "$(sed -n 's/^Font=//p' "$HOME/.minttyrc" | tr -d '\r' | tail -n 1)"
fi
if command -v dconf >/dev/null; then
  check "Ubuntu's terminal gets Rex's font and colors" bash -c \
    'dconf dump "$1/" | tee /dev/stderr | grep -q "JetBrainsMono Nerd Font 10" && dconf dump "$1/" | grep -q "#0d1117"' _ "$profile"
  check "its other settings stay" same "$(dconf read "$profile/scrollback-lines")" 4321
fi
check "your own Git settings win" same "$(git config --global --includes pull.ff)" true
check "shared Git settings apply" same "$(git config --global --includes fetch.prune)" true
check "Git accepts the SSH settings" ssh -G example.com

check "new projects don't learn a sign-in" bash -c '! grep -q @ "$HOME/.config/dev-setup/source"'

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
# new_project <name> [answer]...: the same as choosing Custom with these answers.
new_project() {
  local name="$1" answers="" answer
  shift
  for answer in "$@"; do answers="$answers -d '$answer'"; done
  in_shell "
    set -e
    copier copy --defaults --vcs-ref HEAD $answers '$repo' $project/$name
    cd $project/$name
    git init -q && git add . && mise trust -q"
}
passes() { in_shell "cd $project/$1 && mise install -q && mise run check"; }
every='languages=[rust, python, typescript, cpp]'
check "Enter makes a new project" new_project default
check "it is a Rust app under Apache 2.0, with a check on GitHub" \
  bash -c "cd $project/default && grep -q 'Apache License' LICENSE && test -f src/main.rs && test -f .github/workflows/check.yml && ! test -e .devcontainer"
check "it passes its own checks" passes default
check "an app in every language" new_project apps setup=custom "$every" license=mit
check "it passes its own checks" passes apps
check "a library in every language" new_project libraries setup=custom "$every" kind=library checks=local
check "it passes its own checks" passes libraries
check "a private project without a language" new_project none setup=custom 'languages=[]' license=private checks=local
check "it has no license and no check on GitHub" bash -c "cd $project/none && ! test -e LICENSE && ! test -e .github/workflows"
check "it passes its own checks" passes none
# The Python and TypeScript library files differ when they sit at the top.
for language in python typescript; do
  check "a $language library" new_project "$language" setup=custom "languages=[$language]" kind=library
  check "it passes its own checks" passes "$language"
done
if [ "$os" = linux ] && docker info >/dev/null 2>&1; then
  check "a project that runs in a container" new_project container setup=custom 'languages=[rust, python]' place=docker
  check "it passes its own checks inside the container" in_shell "
    set -e
    cd $project/container
    npx -y @devcontainers/cli@0.93.0 up --workspace-folder . --remote-env MISE_GITHUB_TOKEN=${MISE_GITHUB_TOKEN:-}
    npx -y @devcontainers/cli@0.93.0 exec --workspace-folder . mise run check"
fi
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
check "undo removes the shared settings" test ! -e "$HOME/.config/dev-setup/shell.zsh"

exit "$failed"
