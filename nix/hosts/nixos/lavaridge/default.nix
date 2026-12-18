{
  features,
  inputs,
  self,
  ...
}: {
  flake.nixosConfigurations.lavaridge = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    specialArgs = {inherit self;};
    modules = [self.nixosModules.lavaridge];
  };

  flake.nixosModules.lavaridge = {
    networking.hostName = "lavaridge";
    system.stateVersion = "26.05";
    home-manager.users.aly.imports = [self.homeModules.albedo] ++ features.home ++ features.desktopHome ++ [self.homeModules.himalaya];

    imports =
      features.nixos
      ++ [
        self.nixosModules.helium
        self.nixosModules.openlogi
        self.nixosModules.zen
        self.nixosModules.docker
        self.nixosModules.gnome
        self.nixosModules.homebrew
        self.nixosModules.nfsClient
        self.nixosModules.remoteBuilds
      ]
      ++ features.physicalNixos
      ++ features.desktopNixos
      ++ [self.nixosModules.linger];
  };

  blzrd.nodes.lavaridge = {
    output = self.nixosConfigurations.lavaridge.config.system.build.toplevel;
    type = "nixos";
    user = "root";
  };
}
