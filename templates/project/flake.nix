{
  description = "__PROJECT__";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {
    self,
    nixpkgs,
    git-hooks,
    ...
  }: let
    forAllSystems = f:
      nixpkgs.lib.genAttrs ["x86_64-linux" "aarch64-linux" "aarch64-darwin"]
      (system: f system nixpkgs.legacyPackages.${system});
  in {
    checks = forAllSystems (system: pkgs: {
      git-hooks = import ./nix/git-hooks.nix {inherit git-hooks system pkgs;};
    });

    devShells = forAllSystems (system: pkgs: {
      default = import ./nix/devshell.nix {
        inherit pkgs;
        git-hooks = self.checks.${system}.git-hooks;
      };
    });

    formatter = forAllSystems (_: pkgs: pkgs.alejandra);
  };
}
