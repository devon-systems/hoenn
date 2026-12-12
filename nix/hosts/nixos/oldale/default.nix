{
  inputs,
  self,
  ...
}: {
  config = {
    flake.nixosConfigurations.oldale = inputs.nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";

      modules = [
        inputs.determinate.nixosModules.default
        inputs.sops-nix.nixosModules.sops
        self.nixosModules.aly
        self.nixosModules.comin
        self.nixosModules.default
        self.nixosModules.devVm
        self.nixosModules.docker
        self.nixosModules.oldale
        self.nixosModules.tailscale
      ];

      specialArgs = {inherit self;};
    };

    blzrd.nodes.oldale = {
      output = self.nixosConfigurations.oldale.config.system.build.toplevel;
      type = "nixos";
      user = "root";
    };
  };
}
