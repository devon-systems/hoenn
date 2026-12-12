{
  inputs,
  self,
  ...
}: {
  config = {
    flake.nixosConfigurations.dewford = inputs.nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";

      modules = [
        inputs.determinate.nixosModules.default
        inputs.sops-nix.nixosModules.sops
        self.nixosModules.aly
        self.nixosModules.comin
        self.nixosModules.default
        self.nixosModules.devVm
        self.nixosModules.dewford
        self.nixosModules.docker
        self.nixosModules.tailscale
      ];

      specialArgs = {inherit self;};
    };

    blzrd.nodes.dewford = {
      output = self.nixosConfigurations.dewford.config.system.build.toplevel;
      type = "nixos";
      user = "root";
    };
  };
}
