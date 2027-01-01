# Choices

One line of reason for each piece, checked on each project's own pages on December 30, 2026, and for Rex on January 1, 2027. Each one can be swapped by changing the file named last.

| Piece | Pick | Why | Change it in |
| --- | --- | --- | --- |
| Machine setup | [mise](https://github.com/jdx/mise) (MIT) | One tool installs apps, tools and settings files on all three systems, shows a plan first, and keeps history for undo. | `setup` |
| Apps and packages | apt, Homebrew casks, snap, winget, through mise | Each system's own source, from one list. mise doesn't need Homebrew installed. | `machines/config*.toml` |
| Tool versions | mise | The same exact versions everywhere, with checksums. Projects can choose their own. | `machines/conf.d/` |
| Shell | zsh on macOS and Ubuntu, [Git Bash](https://gitforwindows.org) (GPL) on Windows | Git Bash comes with Git and runs the same commands. zsh has no native Windows version. Both read one shared file. Nothing else in this repo depends on the shell. | `terminal/common.sh`, `terminal/shell.zsh`, `terminal/shell.bash` |
| Shell plugins | [zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions) (MIT), [zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting) (BSD) | Two plugins fixed to one commit need no plugin manager. Git Bash goes without them. | `machines/config.toml` |
| Prompt | [Starship](https://github.com/starship/starship) (ISC) | One settings file for every shell and system, good defaults, shows the machine name over SSH. | `terminal/starship.toml` |
| Terminal window and sessions | [Rex](https://www.superlogical.com/rex) (free, closed source) | Chosen on January 1, 2027, after using it: a native window, and sessions that keep running and open from another machine over SSH. What it costs: it isn't open source, its window exists for macOS and as a Windows beta but not for Linux yet, and its font and colors can't be set from a file. | `setup`, `machines/config.rex-macos.toml` |
| Colors | Merino Dark | One dark set that comes with Rex, chosen on January 1, 2027. VS Code's terminal, Ubuntu's own terminal and Git Bash's window get the same values, which are also in [iTerm2-Color-Schemes](https://github.com/mbadolato/iTerm2-Color-Schemes) (MIT). | `editor/terminal.json`, `machines/config.desktop-windows.toml` |
| Font | [JetBrains Mono Nerd Font](https://github.com/ryanoasis/nerd-fonts) (OFL) | Clear for code and has the icons some tools draw. | `machines/config.font-*.toml` |
| Editor | VS Code | Runs everywhere, and its remote, Python and C++ extensions have no full open source match. The source is MIT, Microsoft's download has its own license; VSCodium is the open build. Its terminal gets the same shell, prompt, font and colors as Rex. | `machines/config.vscode-*.toml`, `machines/config.desktop-*.toml`, `editor/` |
| Git and SSH | Plain settings files | A few safe defaults. Your own settings win. `gh auth login` sets up the sign-in. | `terminal/gitconfig` |
| Secrets | `.env` ignored everywhere, [Betterleaks](https://github.com/betterleaks/betterleaks) (MIT) | Gitleaks' own author moved work there and only fixes security problems in Gitleaks. | `templates/starter/` |
| Checks before commits | [prek](https://github.com/j178/prek) (MIT) | One fast file that reads the common pre-commit format, so its many ready checks work. | `templates/starter/` |
| Project starter | [Copier](https://github.com/copier-org/copier) (MIT) | Copies only the starter and can bring later improvements into old projects. GitHub's template button can't do either. | `copier.yml`, `templates/` |
| Work in a container | [Dev Containers](https://containers.dev) (open standard, MIT tools), when you choose it | VS Code, GitHub and other editors open the same file. The container gets its tools from the project's `mise.toml`, so there is one list. It isn't the default, because the tools already have fixed versions and work faster outside. You install Docker yourself: Docker Desktop has its own license. | `templates/starter/` |
| Ignore files | A short version of [GitHub's collection](https://github.com/github/gitignore) (CC0) | Only the parts for the languages you pick. | `templates/starter/.gitignore.jinja` |
| Checks for Python | [ruff](https://github.com/astral-sh/ruff), [ty](https://github.com/astral-sh/ty), [pytest](https://github.com/pytest-dev/pytest) (all MIT) | Two fast tools replace Black, isort, flake8 and mypy. They also stop SQL built from text, hidden errors, calls without a time limit and functions without types. | `templates/starter/` |
| Checks for TypeScript | [Biome](https://github.com/biomejs/biome) (MIT or Apache 2.0), the TypeScript compiler, Node's own test runner | One tool instead of Prettier and ESLint. It also stops `any` and promises nobody waits for. | `templates/starter/` |
| Checks for C++ | clang-format, CMake presets, Ninja | One command builds with every warning as an error, then tests. The editor reads the same build. | `templates/starter/` |
| Checks for Rust | rustfmt, Clippy, `cargo test` | The language's own tools, with every warning as an error. Clippy also stops `unwrap` and `panic!` outside tests, hidden errors, numbers cut short without notice, and unsafe code without a reason. | `templates/starter/` |
| Agent rules | [AGENTS.md](https://github.com/agentsmd/agents.md) (MIT) | One file that most coding agents read. `CLAUDE.md` points to it. | `rules/agents.md` |
| Versions | [Semantic Versioning](https://semver.org), [Keep a Changelog](https://keepachangelog.com) | One number that says whether an update is safe, and a list of changes written for people. Releases are due weekly when something changed, so nobody has to remember them. Added on January 1, 2027. | `rules/agents.md`, `templates/starter/` |
| Testing | GitHub Actions | Clean macOS, Ubuntu and Windows machines, and Macs already in use. Started by hand after a change to the setup or the starter. | `.github/workflows/test.yml` |

## Looked at and left out

- **chezmoi, Nix, Ansible:** good at one part each. mise covers the parts we need with one file format, and Nix has no native Windows.
- **Zellij:** our pick until January 2027. It is open source, runs on all three systems and reads one settings file, so it is the way back if Rex doesn't work out. `./setup` removes it from machines that have it.
- **Ghostty, WezTerm, tmux, psmux:** Ghostty has no Windows version, WezTerm's last stable release is from February 2024, tmux has no native Windows, and psmux is Windows only.
- **Oh My Posh:** as capable as Starship. Starship needs less configuration for the same prompt.
- **PowerShell 7, and zsh from MSYS2, on Windows:** PowerShell worked in our tests but is a second set of commands and settings. MSYS2 is a second Unix layer beside Git Bash, with its own home folder.
- **NixOS:** the fixed versions and the one command already make machines the same, on systems you don't have to replace.
- **Written style rules per language:** the checks above enforce them, so nobody has to remember them. `rules/agents.md`, and `rules/rust.md` for Rust, hold only what a tool can't check.
- **A `development` branch and contributing guide in every project:** one protected `main` and small pull requests do the same with less to keep up.
- **release-please, release-plz, semantic-release:** they build the release from commit titles, in GitHub Actions or for one language. The rules in `rules/agents.md` work in every language and without Actions.
- **A plugin manager, Oh My Zsh:** too much for two plugins.
- **A password store (fnox, SOPS):** add one to a project when it first has a secret to share.
- **Extras such as zoxide, bat, eza, delta:** nice, not needed for the same flow. Add your own with `mise use -g`.
