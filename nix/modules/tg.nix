{inputs, ...}: {
  flake.homeModules.tg = {pkgs, ...}: {
    key = "hoenn.homeModules.tg";
    home.packages = [inputs.tg.packages.${pkgs.stdenv.hostPlatform.system}.tg];
  };
}
