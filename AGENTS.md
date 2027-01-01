# dev-setup

Sets up a developer machine on macOS, Ubuntu and Windows. Start with README.md; CHOICES.md has the reasons.

- Run every check: `mise run check`
- Test the setup: `tests/test.sh` changes real settings, so it runs only in GitHub Actions or on a throwaway machine.
- `setup` must work with bash 3.2 on macOS and with Git Bash on Windows: a new machine has nothing newer.
- A change for one system needs its match on the others, or a line in README.md saying why not.
- Everything here is public or will be. No names, emails, machine names, addresses, keys or tokens.
- After changing a tool version, run the "lock" workflow so `machines/mise.lock` matches.
- The version is in `VERSION`. Copier gives `new-project` and `copier update` the newest tag, not the newest commit, so a change to the starter or the rules reaches projects with the next release. `./setup update` always gets the newest `main`.
- Follow the working rules in [rules/agents.md](rules/agents.md). New projects get the same ones.
