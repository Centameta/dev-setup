# Run by zsh from MSYS2: what works, which programs are used, how paths are passed on.
print "home: $HOME  zsh: $ZSH_VERSION  system: $(uname -s)"
for t in git mise starship zellij fzf rg gh node python uv code tmux; do print "$t -> $(command -v $t)"; done
git config --list --show-origin --global | head -5
print "plugins: ${+functions[_zsh_autosuggest_start]} ${+functions[_zsh_highlight]}  aliases: ${+aliases[gs]}  prompt: ${+functions[prompt_starship_precmd]} ${#PROMPT}"
show='import sys; print(sys.argv[1:])'
print -n 'arguments as written: /usr/bin /repos/a/b --out=/tmp/x /c/Users -> '; python -c "$show" /usr/bin /repos/a/b --out=/tmp/x /c/Users
print -n 'the same with MSYS_NO_PATHCONV=1            -> '; MSYS_NO_PATHCONV=1 python -c "$show" /usr/bin /repos/a/b --out=/tmp/x /c/Users
zmodload zsh/datetime
t() { local n=$1 s=$EPOCHREALTIME i; shift; for ((i=0;i<20;i++)); do "$@" >/dev/null 2>&1; done; printf '%-34s %5.0f ms each\n' "$n" $(( (EPOCHREALTIME-s)*1000/20 )); }
t 'zsh: start an MSYS2 program' /usr/bin/true
t 'zsh: start a Windows program' rg --version
t 'zsh: git status' git status
t 'zsh: starship prompt' starship prompt
forks() { local x; for i in {1..5}; do x=$(:); done }
t 'zsh: five subshells' forks
