{
  features,
  inputs,
  self,
  ...
}: {
  flake.darwinModules.verdanturf = {
    networking = let
      hostName = "verdanturf";
    in {
      inherit hostName;
      computerName = hostName;
      localHostName = hostName;
    };
    system.stateVersion = 6;
    home-manager.users.aly.imports = features.home ++ features.desktopHome ++ [self.homeModules.himalaya];
  };

  flake.darwinConfigurations.verdanturf = inputs.nix-darwin.lib.darwinSystem {
    specialArgs = {inherit self;};
    modules = features.darwin ++ [self.darwinModules.verdanturf];
  };
}
