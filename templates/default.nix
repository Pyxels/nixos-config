rec {
  default = dev-shell;

  dev-shell = {
    path = ./dev-shell;
    description = "A minimal devshell template";
    welcomeText = ''
      # Minimal Dev Shell Template
      ## Intended usage
      Simple flake to initialize a dev shell using direnv.
      Run `direnv allow` to enable automatic dev shell loading.
    '';
  };

  project = {
    path = ./project;
    description = "A language agnostic project: dev shell, hooks, just, GitHub CI and release-please";
    welcomeText = ''
      # Project Template
      ## Next steps
      1. `nix run nixpkgs#just -- init <name>`: names the project, stages the files (git init when needed) and removes itself
      2. `direnv allow`
      3. Add the language's tools to `nix/devshell.nix`, its hooks to `nix/git-hooks.nix` and its checks to `checks` in `flake.nix`
      4. On GitHub, enable Settings > Actions > General > "Allow GitHub Actions to create and approve pull requests", so release-please can open its release PR. Or, once the repo is on GitHub: `gh api -X PUT 'repos/{owner}/{repo}/actions/permissions/workflow' -F can_approve_pull_request_reviews=true`
    '';
  };
}
