{
  pkgs,
  git-hooks,
}:
pkgs.mkShell {
  inherit (git-hooks) shellHook;
  packages =
    git-hooks.enabledPackages
    ++ (with pkgs; [
      just # the JUSTFILE at the repo root
    ]);
}
