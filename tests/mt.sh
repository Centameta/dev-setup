set -e
cat > /tmp/q.sh <<'Q'
stty -echo; exec >/tmp/q.out; for q in 11 50; do printf "\e]$q;?\a" >/dev/tty; read -t2 -s -d $'\a' a; echo "$q ${a#?}" | cat -v; done; printf "\e[16t" >/dev/tty; read -t2 -s -d t a; echo "cell ${a#?}"
Q
ask(){ rm -f /tmp/q.out; /usr/bin/mintty -w normal -e /usr/bin/bash /tmp/q.sh & sleep 10; echo "== $1"; cat /tmp/q.out; }
if [ "$1" = own ]; then printf "FontHeight=12\nScrollbackLines=4321\n" >~/.minttyrc; cp ~/.minttyrc /tmp/own; fi
new=$(git rev-parse HEAD); git checkout -q c85c200; ./setup --yes >/tmp/log 2>&1 || { tail -30 /tmp/log; exit 1; }; git checkout -q $new
ask "before"; ./setup preview | head -12; ./setup --yes >/tmp/log 2>&1 || { tail -30 /tmp/log; exit 1; }; tail -7 /tmp/log; ask "after the update"; ./setup undo --yes | tail -1; ask "undone"
if [ "$1" = own ]; then cat -A ~/.minttyrc; cmp ~/.minttyrc /tmp/own && echo "RESULT own file exactly as before"; else [ ! -e ~/.minttyrc ] && echo "RESULT no file left"; fi
