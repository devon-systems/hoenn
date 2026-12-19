_: {
  flake.nixosModules.networkmanager = {
    key = "hoenn.nixosModules.networkmanager";
    networking.networkmanager.enable = true;
  };
}
