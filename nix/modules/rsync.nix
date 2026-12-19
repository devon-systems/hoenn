_: {
  flake.nixosModules.rsync = {pkgs, ...}: {
    environment.systemPackages = [pkgs.rsync];
  };
}
