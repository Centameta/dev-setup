echo "home $HOME, bash $BASH_VERSION, git $(command -v git), Zellij shell: $(grep default_shell "$APPDATA/Zellij/config/config.kdl")"
t() {
  local n="$1" s i
  shift
  s=$(date +%s%N)
  for ((i = 0; i < 20; i++)); do "$@" >/dev/null 2>&1; done
  printf '%-34s %5d ms each\n' "$n" $((($(date +%s%N) - s) / 20000000))
}
t 'start a Git Bash program' /usr/bin/true
t 'start a Windows program' "$(mise which rg)" --version
t 'the same through a mise shim' "$(cygpath "$LOCALAPPDATA")/mise/shims/rg" --version
t 'git status' git status
t 'starship prompt' starship prompt
show='import sys; print(sys.argv[1:])'
printf 'arguments /repos/a/b --out=/tmp/x arrive as: '
python -c "$show" /repos/a/b --out=/tmp/x
printf 'the same with MSYS_NO_PATHCONV=1: '
MSYS_NO_PATHCONV=1 python -c "$show" /repos/a/b --out=/tmp/x
cd /tmp && mkdir -p lab && cd lab && printf '[tasks.hi]\nrun = "echo hi from a task"\n' >mise.toml && mise trust -q && mise run hi
