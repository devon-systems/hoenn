{inputs, ...}: let
  module = key: integration: {
    inherit key;
    imports = [integration];
    sops.age.sshKeyPaths = ["/etc/ssh/ssh_host_ed25519_key"];
  };
in {
  flake = {
    homeModules.sops = {config, ...}: {
      key = "hoenn.homeModules.sops";
      imports = [inputs.sops-nix.homeManagerModules.sops];
      sops.age.sshKeyPaths = ["${config.home.homeDirectory}/.ssh/id_ed25519"];
    };
    nixosModules.sops = module "hoenn.nixosModules.sops" inputs.sops-nix.nixosModules.sops;
    darwinModules.sops = module "hoenn.darwinModules.sops" inputs.sops-nix.darwinModules.sops;
  };
}
