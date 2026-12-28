{
  inputs,
  self,
  ...
}: {
  flake.darwinModules.fortree = {
    networking.hostName = "fortree";
    home-manager.users.aly.imports = with self.homeModules; [
      kubernetes
      opencode
      himalaya
    ];
  };

  flake.darwinConfigurations.fortree = inputs.nix-darwin.lib.darwinSystem {
    modules = with self.darwinModules; [
      workstation
      syncthing
      wireguardHoenn
      fortree
    ];
  };
}
