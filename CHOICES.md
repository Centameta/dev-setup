# Choices

One line of reason for each piece, checked on each project's own pages on December 30, 2026. Each one can be swapped by changing the file named last.

| Piece | Pick | Why | Change it in |
| --- | --- | --- | --- |
| Machine setup | [mise](https://github.com/jdx/mise) (MIT) | One tool installs apps, tools and settings files on all three systems, shows a plan first, and keeps history for undo. | `setup`, `setup.ps1` |
| Apps and packages | apt, Homebrew casks, snap, winget, through mise | Each system's own source, from one list. mise doesn't need Homebrew installed. | `machines/config*.toml` |
| Tool versions | mise | The same exact versions everywhere, with checksums. Projects can choose their own. | `machines/conf.d/` |
| Shell | zsh on macOS and Ubuntu, [PowerShell 7](https://github.com/PowerShell/PowerShell) (MIT) on Windows | zsh doesn't run natively on Windows. Both get the same prompt, aliases and keys. | `terminal/shell.zsh`, `terminal/shell.ps1` |
| Shell plugins | [zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions) (MIT), [zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting) (BSD) | Two plugins fixed to one commit need no plugin manager. PowerShell has both features built in. | `machines/config.toml` |
| Prompt | [Starship](https://github.com/starship/starship) (ISC) | One settings file for every shell and system, good defaults, shows the machine name over SSH. | `terminal/starship.toml` |
| Terminal window and sessions | [Zellij](https://github.com/zellij-org/zellij) (MIT) | The only one we found that is both, on all three systems, with one settings file. Its own window is new (November 2026), and it also runs inside any other terminal. | `terminal/zellij.kdl` |
| Font | [JetBrains Mono Nerd Font](https://github.com/ryanoasis/nerd-fonts) (OFL) | Clear for code and has the icons some tools draw. | `machines/config.desktop-*.toml` |
| Editor | VS Code | Runs everywhere, and its remote, Python and C++ extensions have no full open source match. The source is MIT, Microsoft's download has its own license; VSCodium is the open build. | `machines/config.desktop-*.toml`, `editor/` |
| Git and SSH | Plain settings files | A few safe defaults. Your own settings win. `gh auth login` sets up the sign-in. | `terminal/gitconfig` |
| Secrets | `.env` ignored everywhere, [Betterleaks](https://github.com/betterleaks/betterleaks) (MIT) | Gitleaks' own author moved work there and only fixes security problems in Gitleaks. | `templates/starter/` |
| Checks before commits | [prek](https://github.com/j178/prek) (MIT) | One fast file that reads the common pre-commit format, so its many ready checks work. | `templates/starter/` |
| Project starter | [Copier](https://github.com/copier-org/copier) (MIT) | Copies only the starter and can bring later improvements into old projects. GitHub's template button can't do either. | `copier.yml`, `templates/` |
| Agent rules | [AGENTS.md](https://github.com/agentsmd/agents.md) (MIT) | One file that most coding agents read. `CLAUDE.md` points to it. | `rules/agents.md` |
| Testing | GitHub Actions | Clean macOS, Ubuntu and Windows machines on every change. | `.github/workflows/test.yml` |

## Looked at and left out

- **chezmoi, Nix, Ansible:** good at one part each. mise covers the parts we need with one file format, and Nix has no native Windows.
- **Ghostty, WezTerm, tmux, psmux:** Ghostty has no Windows version, WezTerm's last stable release is from February 2024, tmux has no native Windows, and psmux is Windows only.
- **Oh My Posh:** as capable as Starship. Starship needs less configuration for the same prompt.
- **A plugin manager, Oh My Zsh:** too much for two plugins.
- **A password store (fnox, SOPS):** add one to a project when it first has a secret to share.
- **Extras such as zoxide, bat, eza, delta:** nice, not needed for the same flow. Add your own with `mise use -g`.
