{
  inputs,
  self,
  ...
}: let
  lavaridgePeer = inputs.wg-hoenn.lib.network.nodes.lavaridge;
  petalburgPeer = inputs.wg-hoenn.lib.network.nodes.petalburg;
in {
  flake.nixosModules.mauville = {
    imports = [self.nixosModules.wireguardHoennLan];

    networking.wireguard.interfaces.hoenn.peers = [
      {
        name = "lavaridge";
        inherit (lavaridgePeer) publicKey;
        allowedIPs = ["${lavaridgePeer.address}/32"];
      }
      {
        name = "petalburg";
        inherit (petalburgPeer) publicKey;
        allowedIPs = ["${petalburgPeer.address}/32"];
      }
    ];
  };
}
