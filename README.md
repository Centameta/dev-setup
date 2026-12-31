# dev-setup

One repo that sets up a developer machine. Buy a laptop, clone this, run one command, and it works like every other machine: the same terminal, prompt, tools, Git settings, editor and project starter on macOS, Ubuntu and Windows.

## Set up a machine

**macOS and Ubuntu.** Open the terminal the system comes with:

```sh
git clone https://github.com/Centameta/dev-setup.git ~/dev-setup
~/dev-setup/setup
```

A new Mac asks to install Apple's developer tools the first time `git` runs. Accept, wait for it to finish, then run the line again. On a new Ubuntu, run `sudo apt-get install -y git curl` first.

**Windows 10 or 11.** Open PowerShell:

```powershell
winget install --id Git.Git --exact
```

Open a new PowerShell window, so it finds Git, and run:

```powershell
git clone https://github.com/Centameta/dev-setup.git $HOME\dev-setup
& $HOME\dev-setup\setup.cmd
```

If winget asks you to accept its source terms, read them and answer there.

The setup shows its plan and asks before it changes anything. It asks for your Git name and email if Git doesn't know them; they stay on your machine.

## Commands

| macOS, Ubuntu | Windows | What it does |
| --- | --- | --- |
| `./setup` | `setup.cmd` | Shows the plan, asks, then sets up. Safe to run again. |
| `./setup preview` | `setup.cmd preview` | Shows the plan and changes nothing. |
| `./setup undo` | `setup.cmd undo` | Puts your settings files and login shell back as they were. Installed apps and tools stay. |
| `./setup update` | `setup.cmd update` | Gets the newest version of this repo and sets up again. |

- **Your old zsh files** start fresh, because leftovers are the usual reason two machines behave differently. Copies go to `~/.local/share/dev-setup/previous`. Use `./setup --keep` to keep their lines.
- **A server** without a screen gets no font, editor or terminal window. `./setup --no-desktop` does the same anywhere.

## Every day

- **Terminal:** open Zellij from your apps. Press `Ctrl+g`, then follow the hints at the bottom for tabs, panes and sessions.
- **Search history:** `Ctrl+R`. **Find a file:** `Ctrl+T`. **Accept a grey suggestion:** Right arrow.
- **Short commands:** `gs` status, `ga` add, `gc` commit, `gd` diff, `gl` log, `gp` push, `gu` pull, `mkcd` make a folder and enter it.
- **Your own short commands:** the shared list is `terminal/aliases.txt`.
- **New project:** `new-project my-app` copies the starter, asks for a name and language, and turns on the checks. `copier update` in a project brings in later improvements.

## Make it yours

Shared files are replaced on every run. Your own settings go in files this repo never touches:

| For | File |
| --- | --- |
| zsh | `~/.config/dev-setup/local.zsh` |
| PowerShell | `~/.config/dev-setup/local.ps1` |
| Git | `~/.gitconfig` |
| More tools | `~/.config/mise/config.toml`, or `mise use -g <tool>` |

Never commit a name, email, key, token, machine address or `.env` file here. A check blocks the common ones.

## What's inside

| Folder | Holds |
| --- | --- |
| `machines/` | Apps, tools and languages for each system |
| `terminal/` | Prompt, zsh, PowerShell, Zellij and Git settings |
| `editor/` | VS Code settings and extensions |
| `templates/` | The starter for new projects |
| `rules/` | Working rules for people and agents, and branch rules |
| `tests/` | The full setup, tested on macOS, Ubuntu and Windows |

[CHOICES.md](CHOICES.md) says why each tool is here and what to change to swap it.

## License

Apache 2.0, see [LICENSE](LICENSE). It replaces three earlier Apache 2.0 repos: vm-configs, repo_configs and template-repo.
