{
  inputs,
  self,
  ...
}: {
  flake.darwinModules.mossdeep = {
    networking.hostName = "mossdeep";
    networking.knownNetworkServices = ["Ethernet"];
    home-manager.users.aly.imports = [self.homeModules.opencodeBase];
  };

  flake.darwinConfigurations.mossdeep = inputs.nix-darwin.lib.darwinSystem {
    modules = with self.darwinModules; [
      workstation
      mossdeep
    ];
  };
}
