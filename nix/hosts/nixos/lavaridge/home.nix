{inputs, ...}: {
  flake.nixosModules.lavaridge = {self, ...}: {
    imports = [inputs.home-manager.nixosModules.home-manager];

    home-manager = {
      backupFileExtension = "backup";
      extraSpecialArgs = {inherit self;};
      useGlobalPkgs = true;
      useUserPackages = true;

      users.aly = {...}: {
        home = {
          homeDirectory = "/home/aly";
          stateVersion = "26.05";
          username = "aly";
        };

        imports = [
          self.homeModules.albedo
          self.homeModules.aly
          self.homeModules.desktop
          self.homeModules.himalaya
        ];
      };
    };
  };
}
