{self, ...}: {
  flake.nixosModules.wifi = {config, ...}: {
    imports = [
      self.nixosModules.networkmanager
      self.nixosModules.sops
    ];

    sops.secrets.lilycove-dept-store-wifi = {
      key = "environment";
      sopsFile = self.lib.repoFile "secrets/wifi.yaml";
    };

    networking.networkmanager.ensureProfiles = {
      environmentFiles = [config.sops.secrets.lilycove-dept-store-wifi.path];

      profiles.LilycoveDeptStore = {
        connection = {
          id = "LilycoveDeptStore";
          type = "wifi";
        };

        ipv4.method = "auto";

        ipv6 = {
          addr-gen-mode = "default";
          method = "auto";
        };

        wifi = {
          mode = "infrastructure";
          ssid = "LilycoveDeptStore";
        };

        wifi-security = {
          auth-alg = "open";
          key-mgmt = "wpa-psk";
          psk = "$LilycoveDeptStorePSK";
        };
      };
    };
  };
}
