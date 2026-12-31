# Where commands are found. Read by login shells and by every new terminal.
typeset -U path PATH
path=("$HOME/.local/bin" "${MISE_DATA_DIR:-$HOME/.local/share/mise}/shims" $path)
# Programs you installed with "cargo install". mise adds only Rust itself.
[[ -d "$HOME/.cargo/bin" ]] && path+=("$HOME/.cargo/bin")
[[ -d /opt/homebrew/bin ]] && path+=(/opt/homebrew/bin /opt/homebrew/sbin)
export PATH
