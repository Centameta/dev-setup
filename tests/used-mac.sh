#!/usr/bin/env bash
# Runs the setup on a Mac that somebody already works on: VS Code is there and
# open, and the zsh, Git and SSH files hold their own lines. For CI only.
# usage: tests/used-mac.sh hand|brew|bare   how VS Code and the font got there,
#        or "bare" for a Mac without Homebrew and without VS Code
# shellcheck disable=SC2016,SC2329  # quoted code runs in a new shell; helpers are passed to check
set -euo pipefail
[ "${CI:-}" = true ] && [ "$(uname -s)" = Darwin ] || {
  echo "only run this on a throwaway Mac, with CI=true" >&2
  exit 1
}
cd "$(dirname "$0")/.."
kind="$1"
app="/Applications/Visual Studio Code.app"
out=/tmp/used-mac
mkdir -p "$out"

failed=0
check() {
  local name="$1"
  shift
  if "$@" >"$out/check" 2>&1; then echo "ok    $name"; else
    echo "FAIL  $name"
    sed 's/^/      /' "$out/check"
    failed=1
  fi
}
same() { [ "$1" = "$2" ] || { printf 'expected: %s\ngot:      %s\n' "$2" "$1" && return 1; }; }
# The setup as a person runs it: without what CI switches on by itself.
as_person() { env -u CI -u GITHUB_ACTIONS "$@"; }
in_shell() { env -i HOME="$HOME" USER="$(id -un)" TERM=xterm-256color PATH=/usr/bin:/bin zsh -lic "$1"; }
files=(.zshenv .zprofile .zshrc .gitconfig .ssh/config .config/git/config "Library/Application Support/Code/User/settings.json")
files_now() {
  local file
  for file in "${files[@]}"; do
    if [ -e "$HOME/$file" ]; then echo "$file $(stat -f %Lp "$HOME/$file") $(shasum <"$HOME/$file")"; else echo "$file missing"; fi
  done
}
app_now() {
  /usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app/Contents/Info.plist"
  stat -f '%i %m' "$app" "$app/Contents/MacOS"/*
}
vscode_pid() { pgrep -f "$app/Contents/MacOS/" | head -n 1; }

case "$kind" in
  hand)
    # An older version, as a download that hasn't updated itself yet.
    version="$(curl -fsSL https://update.code.visualstudio.com/api/releases/stable | jq -r '.[4]')"
    curl -fsSL -o "$out/code.zip" "https://update.code.visualstudio.com/$version/darwin-universal/stable"
    ditto -xk "$out/code.zip" /Applications
    mkdir -p "$HOME/Library/Fonts"
    echo "not the same file as the setup's" >"$HOME/Library/Fonts/JetBrainsMonoNerdFont-Regular.ttf"
    ;;
  brew) brew install --quiet --cask visual-studio-code font-jetbrains-mono-nerd-font ;;
  bare) sudo mv /opt/homebrew /opt/homebrew-away ;;
esac
if [ "$kind" != bare ]; then
  # macOS asks before it opens a download for the first time. Somebody who uses
  # VS Code has answered that long ago.
  xattr -dr com.apple.quarantine "$app" || true
  open -a "$app"
  sleep 15
  app_before="$(app_now)"
  pid_before="$(vscode_pid)"
  echo "VS Code $(echo "$app_before" | head -n 1) is open as process $pid_before"
fi

# Installing Rex accepts its terms, so that happens only with REAL_REX=true.
rex_plan="install Rex"
if [ "${REAL_REX:-}" != true ]; then
  mkdir -p /Applications/Rex.app
  rex_plan="keep the Rex you have"
fi
mkdir -p "$HOME/.nvm" "$HOME/.ssh" "$HOME/.config/git" "$HOME/Library/Application Support/Code/User"
echo 'nvm() { echo "own nvm"; }' >"$HOME/.nvm/nvm.sh"
mkdir -p "$HOME/.cargo/bin"
printf '#!/bin/sh\necho own cargo tool\n' >"$HOME/.cargo/bin/cargo-own"
chmod +x "$HOME/.cargo/bin/cargo-own"
cat >"$HOME/.zshenv" <<'TEXT'
export COMPANY_TOKEN=do-not-print-1
TEXT
cat >"$HOME/.zprofile" <<'TEXT'
eval "$(/opt/homebrew/bin/brew shellenv)"
export PATH="$HOME/do-not-print-2/bin:$PATH"
TEXT
cat >"$HOME/.zshrc" <<'TEXT'
ZSH_THEME="robbyrussell"
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"
eval "$(pyenv init -)"
. "$HOME/.cargo/env"
# >>> conda initialize >>>
__conda_setup="$('/opt/conda/bin/conda' 'shell.zsh' 'hook' 2> /dev/null)"
export OPENAI_API_KEY="do-not-print-3"
alias deploy='curl -H "do-not-print-4" example.com'
TEXT
chmod 600 "$HOME/.zshenv"
cat >"$HOME/.ssh/config" <<'TEXT'
Host *
  ServerAliveInterval 5
  AddKeysToAgent no

Host box
  HostName box.example.com
  User somebody
  IdentityFile ~/.ssh/box
TEXT
chmod 600 "$HOME/.ssh/config"
printf '[pull]\n\tff = true\n[fetch]\n\tprune = false\n[alias]\n\tst = status\n[init]\n\tdefaultBranch = trunk' >"$HOME/.gitconfig"
printf '[rerere]\n\tenabled = false\n' >"$HOME/.config/git/config"
printf '{\n  // mine\n  "editor.fontSize": 17,\n  "workbench.colorTheme": "Mine"\n}\n' >"$HOME/Library/Application Support/Code/User/settings.json"
before="$(files_now)"

echo "== preview"
as_person ./setup preview 2>&1 | tee "$out/preview"
check "preview changes nothing" same "$(files_now)" "$before"
check "preview shows no warnings" bash -c '! grep -iE "warn|error|not trusted" "$1"' _ "$out/preview"
check "preview shows no values" bash -c '! grep "do-not-print" "$1"' _ "$out/preview"
for text in "sets COMPANY_TOKEN" "sets OPENAI_API_KEY" "sets up nvm" "sets up pyenv" "sets up conda" "sets up cargo" \
  "sets up brew" "changes PATH" "aliases: deploy" "$rex_plan"; do
  check "preview says: $text" grep -q "$text" "$out/preview"
done
if [ "$kind" != bare ]; then
  check "preview keeps VS Code" bash -c 'grep -q "keep the VS Code" "$1" && ! grep -q "visual-studio-code" "$1"' _ "$out/preview"
  check "preview keeps the font" bash -c '! grep -q "jetbrains" "$1"' _ "$out/preview"
fi

echo "== setup"
as_person ./setup --yes
if [ "$kind" != bare ]; then
  check "VS Code is the same app" same "$(app_now)" "$app_before"
  check "VS Code is still open" same "$(vscode_pid)" "$pid_before"
  check "there is one VS Code" test ! -e "$HOME/Applications/Visual Studio Code.app"
  check "brew works in a new terminal" in_shell 'brew --version'
else
  check "VS Code is installed" test -x "$app/Contents/Resources/app/bin/code"
fi
check "VS Code's signature is good" codesign --verify --deep "$app"
"$app/Contents/Resources/app/bin/code" --list-extensions >"$out/extensions"
check "VS Code has the extensions" bash -c 'for e in $(cat editor/extensions.txt); do grep -qix "$e" "$1" || { echo "$e is missing"; exit 1; }; done' _ "$out/extensions"
check "the tools work" in_shell 'set -e; for t in mise starship fzf rg fd jq gh uv copier prek betterleaks node python cargo; do command -v $t; $t --version >/dev/null; done'
check "no tool is missing" in_shell 'cd && [ -z "$(mise ls --missing 2>&1)" ]'
check "old lines are off" in_shell '[ -z "${COMPANY_TOKEN:-}${OPENAI_API_KEY:-}${NVM_DIR:-}" ]'
check "old lines can be found" bash -c 'cd ~/.local/share/dev-setup/previous && grep -q do-not-print-1 .zshenv && grep -q do-not-print-2 .zprofile && grep -q do-not-print-3 .zshrc'
check "only you can read the copies" same "$(stat -f %Lp "$HOME/.local/share/dev-setup/previous")" 700
sed -n 2,3p "$HOME/.local/share/dev-setup/previous/.zshrc" >"$HOME/.config/dev-setup/local.sh"
check "a line copied to local.sh works again" in_shell '[ "$(nvm)" = "own nvm" ]'
cp "$HOME/.config/dev-setup/local.sh" "$out/local.sh"
check "programs from cargo install are found" in_shell '[ "$(cargo-own)" = "own cargo tool" ]'
git_value() { (cd / && git config "$1"); }
check "your Git settings win" same "$(git_value pull.ff) $(git_value fetch.prune) $(git_value alias.st) $(git_value init.defaultBranch)" "true false status trunk"
check "Git settings in ~/.config/git win" same "$(git_value rerere.enabled)" false
check "Git gets the shared settings" same "$(git_value push.autoSetupRemote)" true
ssh -G box >"$out/ssh"
check "your SSH settings win" bash -c 'for l in "serveraliveinterval 5" "addkeystoagent false" "user somebody" "hostname box.example.com" "identityfile ~/.ssh/box"; do grep -qx "$l" "$1" || { echo "$l"; cat "$1"; exit 1; }; done' _ "$out/ssh"
check "SSH file keeps its permissions" same "$(stat -f %Lp "$HOME/.ssh/config")" 600
check "your VS Code settings stay" bash -c 'f="$HOME/Library/Application Support/Code/User/settings.json"; grep -q "// mine" "$f" && grep -q "\"editor.fontSize\": 17" "$f" && grep -q "\"workbench.colorTheme\": \"Mine\"" "$f"'

echo "== look"
if [ "${REAL_REX:-}" = true ]; then
  rex_app="/Applications/Rex.app"
  check "Rex's signature is good" codesign --verify --deep --strict "$rex_app"
  check "macOS accepts Rex" spctl --assess --type execute "$rex_app"
  # By its path, because macOS needs a while to learn the name of a new app.
  open "$rex_app"
  sleep 12
  check "the Rex app opens" pgrep -fl Rex.app
  cat >"$out/windows.swift" <<'TEXT'
import CoreGraphics
let all = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as! [[String: Any]]
for w in all where (w["kCGWindowLayer"] as! Int) == 0 {
  let size = w["kCGWindowBounds"] as! [String: Any]
  print(w["kCGWindowOwnerName"]!, size["Width"]!, size["Height"]!)
}
TEXT
  swift "$out/windows.swift" >"$out/windows" 2>&1 || true
  cat "$out/windows"
  check "a Rex window is on the screen" grep -q "^Rex" "$out/windows"
fi

echo "== second run"
after="$(files_now)"
as_person ./setup --yes >"$out/second" 2>&1
check "a second run changes nothing" same "$(files_now)" "$after"

echo "== undo"
as_person ./setup undo --yes >"$out/undo" 2>&1
check "undo brings back every file exactly" same "$(files_now)" "$before"
check "undo keeps your local.sh" cmp "$out/local.sh" "$HOME/.config/dev-setup/local.sh"
if [ "$kind" != bare ]; then
  check "undo leaves VS Code alone" same "$(app_now)" "$app_before"
fi
exit "$failed"
