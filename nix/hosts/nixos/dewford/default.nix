{
  features,
  inputs,
  self,
  ...
}: {
  flake.nixosModules.dewford = {
    networking.hostName = "dewford";
    system.stateVersion = "26.05";
    home-manager.users.aly.imports = features.home ++ [self.homeModules.neovimLight];
  };

  flake.nixosConfigurations.dewford = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    specialArgs = {inherit self;};
    modules =
      features.nixos
      ++ features.devVm
      ++ [self.nixosModules.dewford];
  };

  blzrd.nodes.dewford = {
    output = self.nixosConfigurations.dewford.config.system.build.toplevel;
    type = "nixos";
    user = "root";
  };
}
