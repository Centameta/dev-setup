# dev-setup

One repo that sets up a developer machine. Buy a laptop, clone this, run one command, and it works like every other machine: the same terminal, prompt, tools, Git settings, editor and project starter on macOS, Ubuntu and Windows.

## Set up a machine

**macOS and Ubuntu.** Open the terminal the system comes with:

```sh
git clone https://github.com/Centameta/dev-setup.git ~/dev-setup
~/dev-setup/setup
```

A new Mac asks to install Apple's developer tools the first time `git` runs. Accept, wait for it to finish, then run the line again. On a new Ubuntu, run `sudo apt-get install -y git curl` first.

**Windows 10 or 11.** Open PowerShell, install Git, and answer winget's question about its terms if it asks:

```powershell
winget install --id Git.Git --exact
```

Then open **Git Bash** from the Start menu and run the same two lines as above. Git Bash is the terminal shell on Windows from then on. Rust and C++ projects also need Microsoft's C++ Build Tools, which the setup doesn't install. C++ projects look for the compiler on your Path, so open Git Bash or VS Code from Microsoft's "Developer Command Prompt" to build one.

The setup shows its plan and asks before it changes anything. It asks for your Git name and email if Git doesn't know them; they stay on your machine.

## Commands

| Command | What it does |
| --- | --- |
| `./setup` | Shows the plan, asks, then sets up. Safe to run again. |
| `./setup preview` | Shows the plan and changes nothing. |
| `./setup undo` | Puts your settings files, login shell and the look of Ubuntu's terminal back as they were. Installed apps and tools stay. |
| `./setup update` | Gets the newest version of this repo and sets up again. |

- **Your old shell files** (zsh, or bash on Windows) start fresh, because leftovers are the usual reason two machines behave differently. Copies go to `~/.local/share/dev-setup/previous`. The preview lists what the old lines set, without their values. Copy what you still need into `~/.config/dev-setup/local.sh`, or use `./setup --keep` to keep all of it.
- **VS Code and the font** stay as they are when you already have them. Only VS Code's settings and extensions change.
- **A server** without a screen gets no font, editor or terminal window. `./setup --no-desktop` does the same anywhere, also inside an Ubuntu container when you want a separate place to work.

## Every day

- **Terminal:** [Rex](https://www.superlogical.com/rex/docs). Sessions keep running when you close its window, on your own machine and on others you open over SSH. See [Rex on each system](#rex-on-each-system).
- **VS Code's terminal** has the same shell, prompt, font and colors, and so do Ubuntu's own terminal and Git Bash's own window. Rex's sessions open only in Rex's own window.
- **Search history:** `Ctrl+R`. **Find a file:** `Ctrl+T`. **Accept a grey suggestion** (macOS and Ubuntu): Right arrow.
- **Short commands:** `gs` status, `ga` add, `gc` commit, `gd` diff, `gl` log, `gp` push, `gu` pull, `mkcd` make a folder and enter it.
- **New project:** `new-project my-app` asks one question. Press Enter for a Rust app on your machine, with the Apache 2.0 license and checks on GitHub. Pick Custom to choose the languages, this machine or a Docker container, the license, app or library, and where the checks run.
- **Every new project has** formatting and checks before each commit, ignore files, a README with a folder list, a changelog, rules for people and agents, and the VS Code extensions to use. `mise run check` formats, finds common mistakes, checks types and runs the tests.
- **Find a bug step by step:** press `F5` in VS Code on a Python, JavaScript or TypeScript file. No setup file is needed in the project.
- **Later improvements:** `copier update` in a project brings in the starter's newest release. New projects start from that release too. It shows your earlier answers, so press Enter to keep them.

## Rex on each system

Rex is free and needs no account, but it isn't open source. Installing it accepts [its terms](https://www.superlogical.com/terms).

- **macOS 15 or newer:** the setup installs the app, or keeps the one you have.
- **Ubuntu:** the setup installs Rex's server. There is no Rex window for Linux yet, so `Ctrl+Alt+T` opens Ubuntu's own terminal, with the same shell and prompt. To work on this machine from Rex on a Mac, choose **Add Remote Host** there and enter `ssh://you@machine`. Run `loginctl enable-linger` once on Ubuntu, so sessions stay when you log out.
- **Windows:** the app is a beta that you download yourself, after signing in with Discord on [Rex's installation page](https://www.superlogical.com/rex/docs/installation). Until then, Git Bash opens in its own window.

Rex keeps its looks in the app, not in a file, so set these once in each Rex window:

| Setting | Value |
| --- | --- |
| Terminal font, size | `JetBrainsMono Nerd Font`, 13. Windows lists the font as `JetBrainsMono NF`. |
| Themes > Dark Mode | `Merino Dark`, one of Rex's own themes |
| Shells > Startup Command (Windows) | `"C:\Program Files\Git\bin\bash.exe" -l -i`, or the path that the setup prints at the end |

Your own shortcuts go in `~/.config/rex/init.lua`, or `%AppData%\rex\init.lua` on Windows. The setup never touches that file.

## Make it yours

Shared files are replaced on every run. Your own settings go in files this repo never touches:

| For | File |
| --- | --- |
| Your shell, zsh or bash | `~/.config/dev-setup/local.sh` |
| Git | `~/.gitconfig` |
| More tools | `~/.config/mise/config.toml`, or `mise use -g <tool>` |

Never commit a name, email, key, token, machine address or `.env` file here. A check blocks the common ones.

## What's inside

| Folder | Holds |
| --- | --- |
| `machines/` | Apps, tools and languages for each system |
| `terminal/` | Prompt, zsh, bash and Git settings |
| `editor/` | VS Code settings and extensions |
| `templates/` | The starter for new projects |
| `rules/` | Working rules for people and agents, and branch rules |
| `tests/` | The full setup, tested on macOS, Ubuntu and Windows |

[CHOICES.md](CHOICES.md) says why each tool is here and what to change to swap it. [CHANGELOG.md](CHANGELOG.md) lists what changed in each version.

## License

Apache 2.0, see [LICENSE](LICENSE). It replaces three earlier Apache 2.0 repos: vm-configs, repo_configs and template-repo.
