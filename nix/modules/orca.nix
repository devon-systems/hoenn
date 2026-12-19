{self, ...}: {
  flake = {
    homeModules.orca = {
      lib,
      pkgs,
      ...
    }: let
      appImagePattern = {
        aarch64-linux = "orca-linux-arm64.AppImage";
        x86_64-linux = "orca-linux.AppImage";
      };
      inherit (pkgs.stdenv.hostPlatform) system;
    in {
      imports = [self.homeModules.appherder];

      programs.appherder = lib.mkIf (builtins.hasAttr system appImagePattern) {
        enable = true;

        apps.orca.source = {
          type = "github";
          owner = "stablyai";
          repo = "orca";
          tag = "latest";
          pattern = appImagePattern.${system};
        };
      };
    };
  };
}
