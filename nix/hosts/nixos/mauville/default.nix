{
  features,
  inputs,
  self,
  ...
}: {
  flake.nixosModules.mauville = {
    networking.hostName = "mauville";
    system.stateVersion = "26.05";
    home-manager.users.aly.imports = features.home ++ [self.homeModules.himalaya];
  };

  flake.nixosConfigurations.mauville = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    specialArgs = {inherit self;};
    modules =
      features.nixos
      ++ [
        self.nixosModules.headless
        self.nixosModules.k3s
        self.nixosModules.nfsClient
      ]
      ++ features.physicalNixos
      ++ [
        self.nixosModules.linger
        self.nixosModules.mauville
      ];
  };

  blzrd.nodes.mauville = {
    output = self.nixosConfigurations.mauville.config.system.build.toplevel;
    type = "nixos";
    user = "root";
  };
}
