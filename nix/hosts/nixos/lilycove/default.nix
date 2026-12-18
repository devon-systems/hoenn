{
  features,
  inputs,
  self,
  ...
}: {
  flake.nixosModules.lilycove = {
    networking.hostName = "lilycove";
    system.stateVersion = "26.05";
    home-manager.users.aly.imports = features.home ++ features.desktopHome ++ [self.homeModules.himalaya];
  };

  flake.nixosConfigurations.lilycove = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    specialArgs = {inherit self;};
    modules =
      features.nixos
      ++ [
        self.nixosModules.helium
        self.nixosModules.openlogi
        self.nixosModules.zen
        self.nixosModules.docker
        self.nixosModules.nfsClient
        self.nixosModules.gnome
        self.nixosModules.remoteBuilds
      ]
      ++ features.physicalNixos
      ++ features.desktopNixos
      ++ [self.nixosModules.lilycove];
  };
}
