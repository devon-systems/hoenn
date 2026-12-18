{inputs, ...}: let
  module = integration: {
    imports = [integration];
    sops.age.sshKeyPaths = ["/etc/ssh/ssh_host_ed25519_key"];
  };
in {
  flake = {
    homeModules.sops = {config, ...}: {
      imports = [inputs.sops-nix.homeManagerModules.sops];
      sops.age.sshKeyPaths = ["${config.home.homeDirectory}/.ssh/id_ed25519"];
    };
    nixosModules.sops = module inputs.sops-nix.nixosModules.sops;
    darwinModules.sops = module inputs.sops-nix.darwinModules.sops;
  };
}
