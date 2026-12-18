{inputs, ...}: {
  flake.homeModules.tg = {pkgs, ...}: {
    home.packages = [inputs.tg.packages.${pkgs.stdenv.hostPlatform.system}.tg];
  };
}
