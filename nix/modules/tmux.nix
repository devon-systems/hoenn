{inputs, ...}: {
  flake.homeModules.tmux = {pkgs, ...}: {
    programs.tmux = {
      enable = true;
      package = inputs.dvnpkgs.packages.${pkgs.stdenv.hostPlatform.system}.tmux;
    };
  };
}
