t() {
  local n="$1" s i
  shift
  s=$(date +%s%N)
  for ((i = 0; i < 10; i++)); do eval "$*" >/dev/null 2>&1; done
  printf '%-34s %5d ms each\n' "$n" $((($(date +%s%N) - s) / 10000000))
}
declare -p PROMPT_COMMAND
declare -f starship_precmd
t 'fork' '(:)'
t 'mise hook' _mise_hook_prompt_command
t 'starship_precmd' starship_precmd
t 'PS1' 'x="${PS1@P}"'
t 'starship prompt alone' 'starship prompt'
t 'history -a' 'history -a'
t 'jobs' 'x="$(jobs -p)"'
t 'starship time' 'starship time'
t 'login shell, no rc' '"/c/Program Files/Git/bin/bash.exe" --norc -lc :'
t 'mise activate' 'mise activate bash'
t 'starship init' 'starship init bash --print-full-init'
t 'fzf init' 'fzf --bash'
t 'mise hook --force' '_mise_hook --force'
t 'mise --version' 'mise --version'
t 'starship --version' 'starship --version'
STARSHIP_LOG=trace starship timings 2>/dev/null | head -20

ZELLIJ_LOG= ; zellij --version
timeout 20 zellij attach --create-background z; sleep 6
zellij list-sessions
zellij --session z action write-chars 'echo IN_$((3+4))_${BASH_VERSION%%.*}'
zellij --session z action write 13
sleep 3
zellij --session z action dump-screen /tmp/screen.txt; cat /tmp/screen.txt | grep -v '^$' | head -20
timeout 10 zellij kill-all-sessions --yes
