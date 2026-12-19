{
  inputs,
  self,
  ...
}: {
  flake = {
    darwinModules.wireguardHoenn = {config, ...}: {
      key = "hoenn.darwinModules.wireguardHoenn";
      imports = [
        inputs.wg-hoenn.darwinModules.default
        self.darwinModules.sops
      ];

      sops.secrets.wireguard-hoenn-private = {
        sopsFile = self.lib.repoFile "secrets/wireguard-hoenn.yaml";
        key = config.wg-hoenn.nodeName;
      };
      wg-hoenn.privateKeyFile = config.sops.secrets.wireguard-hoenn-private.path;
    };
    nixosModules.wireguardHoenn = {config, ...}: {
      key = "hoenn.nixosModules.wireguardHoenn";
      imports = [
        inputs.wg-hoenn.nixosModules.client
        self.nixosModules.sops
      ];
      sops.secrets.wireguard-hoenn-private = {
        sopsFile = self.lib.repoFile "secrets/wireguard-hoenn.yaml";
        key = config.wg-hoenn.nodeName;
        mode = "0400";
        restartUnits = ["wireguard-hoenn.service"];
      };
      wg-hoenn.privateKeyFile = config.sops.secrets.wireguard-hoenn-private.path;
      networking.firewall.trustedInterfaces = ["hoenn"];
    };
  };
}
