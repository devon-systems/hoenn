{
  features,
  inputs,
  self,
  ...
}: {
  flake.nixosModules.oldale = {
    networking.hostName = "oldale";
    system.stateVersion = "26.05";
    home-manager.users.aly.imports = features.home ++ [self.homeModules.neovimLight];
  };

  flake.nixosConfigurations.oldale = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    specialArgs = {inherit self;};
    modules =
      features.nixos
      ++ features.devVm
      ++ [self.nixosModules.oldale];
  };

  blzrd.nodes.oldale = {
    output = self.nixosConfigurations.oldale.config.system.build.toplevel;
    type = "nixos";
    user = "root";
  };
}
