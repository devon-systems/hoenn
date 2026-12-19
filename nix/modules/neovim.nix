{
  inputs,
  self,
  ...
}: let
  neovimPackage = pkgs: inputs.eevee.packages.${pkgs.stdenv.hostPlatform.system}.sylveon;
in {
  flake.homeModules.neovimLight = {pkgs, ...}: {
    imports = [self.homeModules.neovim];
    hoenn.neovim.package = inputs.eevee.packages.${pkgs.stdenv.hostPlatform.system}.leafeon;
  };

  flake.homeModules.neovim = {
    config,
    lib,
    pkgs,
    ...
  }: {
    key = "hoenn.homeModules.neovim";

    options.hoenn.neovim.package = lib.mkOption {
      type = lib.types.nullOr lib.types.package;
      default = neovimPackage pkgs;
      description = "Neovim package to install for aly.";
    };

    config = lib.mkIf (config.hoenn.neovim.package != null) {
      home.packages = [config.hoenn.neovim.package];
    };
  };
}
