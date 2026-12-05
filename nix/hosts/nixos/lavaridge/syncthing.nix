_: {
  flake.nixosModules.lavaridge = {
    config,
    self,
    ...
  }: let
    syncthingCert = config.sops.secrets.syncthing-cert.path;
    syncthingKey = config.sops.secrets.syncthing-key.path;
  in {
    sops.secrets = {
      syncthing-cert = {
        sopsFile = self + "/secrets/syncthing-lavaridge.yaml";
        key = "cert";
        owner = "aly";
      };

      syncthing-key = {
        sopsFile = self + "/secrets/syncthing-lavaridge.yaml";
        key = "key";
        owner = "aly";
      };
    };

    home-manager.users.aly = {
      imports = [self.homeModules.syncthing];

      services.syncthing.settings = {
        devices.rpduolite.id = "TS3NYPW-XEGIMEE-HPIEQZL-DSXRLKF-RTKDQAW-O3Q4QXG-YMJPJCJ-7OD5AAD";
        folders."~/ROMs".devices = ["rpduolite"];
      };

      hoenn.syncthing = {
        enable = true;
        cert = syncthingCert;
        key = syncthingKey;

        folders = {
          roms.enable = true;
          sync.enable = true;
        };
      };
    };
  };
}
