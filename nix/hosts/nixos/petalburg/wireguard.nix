{
  inputs,
  self,
  ...
}: let
  peer = inputs.wg-hoenn.lib.network.nodes.mauville;
  desktopPeer = inputs.wg-hoenn.lib.network.nodes.lavaridge;
in {
  flake.nixosModules.petalburg = {
    imports = [self.nixosModules.wireguardHoennLan];

    # Use a distinct UDP port from Mauville behind the shared NAT.
    networking.wireguard.interfaces.hoenn.listenPort = 51822;

    networking.wireguard.interfaces.hoenn.peers = [
      {
        name = "mauville";
        inherit (peer) publicKey;
        allowedIPs = ["${peer.address}/32"];
        endpoint = "192.168.1.242:${toString inputs.wg-hoenn.lib.network.listenPort}";
        persistentKeepalive = 25;
      }
      {
        name = "lavaridge";
        inherit (desktopPeer) publicKey;
        allowedIPs = ["${desktopPeer.address}/32"];
        endpoint = "192.168.1.210:51823";
        persistentKeepalive = 25;
      }
    ];
  };
}
