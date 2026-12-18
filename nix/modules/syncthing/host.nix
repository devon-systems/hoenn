{self, ...}: let
  module = {config, ...}: let
    sopsFile = self.lib.repoFile "secrets/syncthing-${config.networking.hostName}.yaml";
  in {
    sops.secrets = {
      syncthing-cert = {
        inherit sopsFile;
        key = "cert";
        owner = "aly";
      };
      syncthing-key = {
        inherit sopsFile;
        key = "key";
        owner = "aly";
      };
    };

    home-manager.users.aly = {
      imports = [self.homeModules.syncthing];
      hoenn.syncthing = {
        enable = true;
        cert = config.sops.secrets.syncthing-cert.path;
        key = config.sops.secrets.syncthing-key.path;
        folders.sync.enable = true;
      };
    };
  };
in {
  flake = {
    nixosModules.syncthing = module;
    darwinModules.syncthing = module;
  };
}
