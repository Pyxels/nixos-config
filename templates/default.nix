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
}
