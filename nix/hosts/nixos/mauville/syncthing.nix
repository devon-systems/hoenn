_: {
  flake.nixosModules.mauville = {
    config,
    self,
    ...
  }: let
    syncthingCert = config.sops.secrets.syncthing-cert.path;
    syncthingKey = config.sops.secrets.syncthing-key.path;
  in {
    systemd.tmpfiles.rules = [
      "d /mnt/Storage/ROMs 0755 aly users -"
    ];

    sops.secrets = {
      syncthing-cert = {
        sopsFile = self.lib.repoFile "secrets/syncthing-mauville.yaml";
        key = "cert";
        owner = "aly";
      };

      syncthing-key = {
        sopsFile = self.lib.repoFile "secrets/syncthing-mauville.yaml";
        key = "key";
        owner = "aly";
      };
    };

    home-manager.users.aly = {
      imports = [self.homeModules.syncthing];

      hoenn.syncthing = {
        enable = true;
        cert = syncthingCert;
        key = syncthingKey;

        folders = {
          roms = {
            enable = true;
            path = "/mnt/Storage/ROMs";
          };
          sync.enable = true;
        };
      };
    };
  };
}
