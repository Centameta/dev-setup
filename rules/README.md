# Rules

- **agents.md:** how people and coding agents work in a project. Every new project gets a copy in its `AGENTS.md`, and `copier update` brings later changes over.
- **branch-rules.json:** protects `main`: pull requests only, squash merges, the `check` job must pass, no approval needed. Import it under the repository's Settings, Rules, Rulesets. On GitHub's free plan it works on public repositories only.
