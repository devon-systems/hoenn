{
  features,
  inputs,
  self,
  ...
}: {
  flake.darwinModules.fortree = {
    networking = let
      hostName = "fortree";
    in {
      inherit hostName;
      computerName = hostName;
      localHostName = hostName;
    };
    system.stateVersion = 6;
    home-manager.users.aly.imports = features.home ++ features.desktopHome ++ [self.homeModules.himalaya];
  };

  flake.darwinConfigurations.fortree = inputs.nix-darwin.lib.darwinSystem {
    specialArgs = {inherit self;};
    modules = features.darwin ++ [self.darwinModules.fortree];
  };
}
