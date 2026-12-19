{inputs, ...}: {
  flake.homeModules.appherder = {
    lib,
    pkgs,
    ...
  }: {
    key = "hoenn.homeModules.appherder";
    imports = [inputs.appherder.homeModules.appherder];

    config = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
      programs.appherder.enable = true;

      services.appherder = {
        enable = true;
        upgrade.enable = true;
      };
    };
  };
}
