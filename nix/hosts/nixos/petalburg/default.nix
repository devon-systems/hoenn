{
  features,
  inputs,
  self,
  ...
}: {
  flake.nixosModules.petalburg = {
    networking.hostName = "petalburg";
    system.stateVersion = "26.05";
    home-manager.users.aly.imports = features.home ++ [self.homeModules.himalaya];
  };

  flake.nixosConfigurations.petalburg = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    specialArgs = {inherit self;};
    modules =
      features.nixos
      ++ [
        self.nixosModules.headless
        self.nixosModules.dewfordVm
        self.nixosModules.oldaleVm
        self.nixosModules.docker
        self.nixosModules.nfsClient
      ]
      ++ features.physicalNixos
      ++ [
        self.nixosModules.linger
        self.nixosModules.petalburg
      ];
  };

  blzrd.nodes.petalburg = {
    output = self.nixosConfigurations.petalburg.config.system.build.toplevel;
    type = "nixos";
    user = "root";
  };
}
