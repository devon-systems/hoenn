{
  features,
  inputs,
  self,
  ...
}: {
  flake.systemConfigs.rustboro = inputs.system-manager.lib.makeSystemConfig {
    allowUnsupportedNixpkgs = true;
    modules = [
      self.systemModules.aly
      self.systemModules.homeManager
      self.systemModules.nixpkgs
      self.systemModules.nix
      self.systemModules.systemManagerCompatibility
      self.systemModules.systemManager
      self.systemModules.zram
      {
        home-manager.users.aly.imports =
          [self.homeModules.appherder]
          ++ features.home
          ++ [self.homeModules.rustboro];
      }
    ];
  };

  blzrd.nodes.rustboro = {
    output = self.systemConfigs.rustboro;
    type = "system-manager";
    user = "root";
  };
}
