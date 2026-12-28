{
  inputs,
  self,
  ...
}: {
  flake = {
    darwinModules.wireguardHoenn = {
      config,
      lib,
      pkgs,
      ...
    }: let
      network = inputs.wg-hoenn.lib.network;
      # A stale UDP mapping can blackhole replies even with persistent keepalives.
      rebind = pkgs.writeShellApplication {
        name = "hoenn-rebind";
        text = ''
          name=/var/run/wireguard/hoenn.name
          [ -r "$name" ] || exit 0
          interface=$(cat "$name")
          wg=${pkgs.wireguard-tools}/bin/wg
          handshake=$("$wg" show "$interface" latest-handshakes)
          read -r peer last <<< "$handshake"
          [ "$peer" = "${network.nodes.${network.hub}.publicKey}" ] || exit 0
          if [ "$last" = 0 ]; then
            last=$(/usr/bin/stat -f %m "$name")
          fi
          if [ $(($(date +%s) - last)) -ge 300 ]; then
            "$wg" set "$interface" listen-port 0
            logger -t hoenn-rebind "Rebound $interface after five minutes without a WireGuard handshake"
          fi
        '';
      };
    in {
      launchd.daemons.hoenn-rebind.serviceConfig = {
        StartInterval = 300;
        ProgramArguments = [(lib.getExe rebind)];
      };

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
