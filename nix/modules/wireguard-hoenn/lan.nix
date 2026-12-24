{
  inputs,
  lib,
  self,
  ...
}: let
  wgNetwork = inputs.wg-hoenn.lib.network;

  # LAN WireGuard mesh endpoints behind the shared home NAT.
  # Mauville keeps wg-hoenn's default listenPort and accepts inbound connections
  # from desktop peers rather than initiating to them.
  lanHosts = {
    mauville = {
      ip = "192.168.1.242";
      inherit (wgNetwork) listenPort;
      initiate = false;
    };
    petalburg = {
      ip = "192.168.1.176";
      listenPort = 51822;
      initiate = true;
    };
    lavaridge = {
      ip = "192.168.1.210";
      listenPort = 51823;
      initiate = true;
    };
  };
in {
  flake.nixosModules.wireguardHoennLan = {config, ...}: let
    hostName = config.networking.hostName;
    thisHost = lanHosts.${hostName} or null;
    otherHosts = lib.filterAttrs (name: _: name != hostName) lanHosts;
    mkPeer = name: peerCfg: let
      node = wgNetwork.nodes.${name};
    in
      {
        inherit name;
        inherit (node) publicKey;
        allowedIPs = ["${node.address}/32"];
      }
      // lib.optionalAttrs (thisHost != null && thisHost.initiate) {
        endpoint = "${peerCfg.ip}:${toString peerCfg.listenPort}";
        persistentKeepalive = 25;
      };
  in {
    key = "hoenn.nixosModules.wireguardHoennLan";
    imports = [
      inputs.wg-hoenn.nixosModules.lan
      self.nixosModules.wireguardHoenn
    ];

    networking.wireguard.interfaces.hoenn = lib.mkIf (thisHost != null) {
      listenPort = lib.mkIf (thisHost.listenPort != wgNetwork.listenPort) thisHost.listenPort;
      peers = lib.mapAttrsToList mkPeer otherHosts;
    };

    networking.firewall.allowedUDPPorts = [config.networking.wireguard.interfaces.hoenn.listenPort];
  };
}
