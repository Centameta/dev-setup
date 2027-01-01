# Changelog

All notable changes to dev-setup are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
[AGENTS.md](AGENTS.md) says when to release and which number comes next.

## [Unreleased]

## [0.1.0] - 2027-01-01

### Added

- `./setup` prepares a machine on macOS, Ubuntu and Windows: tools, languages, terminal, prompt, Git settings, VS Code and font. `preview` shows the plan, `undo` puts settings back, and `update` gets the newest version of this repo.
- Rex as the terminal, with the same font, size and colors in VS Code's terminal, Ubuntu's own terminal and Git Bash's window.
- `new-project` starts a project in Rust, Python, TypeScript or C++, or without a language, with checks, ignore files and working rules. `copier update` brings later improvements into it.
- Working rules for people and coding agents, more rules for Rust, and branch rules for GitHub.
- New projects start with a changelog and a rule for when to release.

[Unreleased]: https://github.com/Centameta/dev-setup/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/Centameta/dev-setup/releases/tag/v0.1.0
