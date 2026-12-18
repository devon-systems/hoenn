{
  features,
  inputs,
  self,
  ...
}: {
  flake.darwinModules.fallarbor = {
    networking = let
      hostName = "fallarbor";
    in {
      inherit hostName;
      computerName = hostName;
      localHostName = hostName;
    };
    system.stateVersion = 6;
    home-manager.users.aly.imports = [self.homeModules.albedo] ++ features.home ++ features.desktopHome ++ [self.homeModules.himalaya];
  };

  flake.darwinConfigurations.fallarbor = inputs.nix-darwin.lib.darwinSystem {
    specialArgs = {inherit self;};
    modules = features.darwin ++ [self.darwinModules.fallarbor];
  };

  blzrd.nodes.fallarbor = {
    output = self.darwinConfigurations.fallarbor.config.system.build.toplevel;
    type = "darwin";
    user = "aly";
  };
}
