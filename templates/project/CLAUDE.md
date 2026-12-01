# __PROJECT__

## Conventions

- Tooling comes from the flake dev shell (direnv). A missing tool goes into `nix/devshell.nix`, never installed globally.
- `just` lists the recipes; `just check` is the commit gate.
- Commits are Conventional Commits, with a scope (`type(scope): ...`) where one applies; release-please turns them into versions and `CHANGELOG.md`.
- Pre-commit hooks (prek via git-hooks.nix) live in `nix/git-hooks.nix` and also run in `nix flake check`. Run all: `prek run --all-files`.
