{
  inputs,
  self,
  ...
}: let
  neovimPackage = pkgs: inputs.eevee.packages.${pkgs.stdenv.hostPlatform.system}.sylveon;
in {
  flake.homeModules.neovimLight = {pkgs, ...}: {
    imports = [self.homeModules.neovim];
    aly.neovim.package = inputs.eevee.packages.${pkgs.stdenv.hostPlatform.system}.leafeon;
  };

  flake.homeModules.neovim = {
    config,
    lib,
    pkgs,
    ...
  }: {
    key = "hoenn.homeModules.neovim";

    options.aly.neovim.package = lib.mkOption {
      type = lib.types.nullOr lib.types.package;
      default = neovimPackage pkgs;
      description = "Neovim package to install for aly.";
    };

    config = lib.mkIf (config.aly.neovim.package != null) {
      home.packages = [config.aly.neovim.package];
    };
  };
}
