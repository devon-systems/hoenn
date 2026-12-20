_: {
  flake.nixosModules.lavaridge = {pkgs, ...}: {
    environment.systemPackages = [pkgs.nvtop];
  };
}
