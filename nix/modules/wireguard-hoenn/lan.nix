{
  inputs,
  self,
  ...
}: {
  flake.nixosModules.wireguardHoennLan = {config, ...}: {
    imports = [
      inputs.wg-hoenn.nixosModules.lan
      self.nixosModules.wireguardHoenn
    ];
    networking.firewall.allowedUDPPorts = [config.networking.wireguard.interfaces.hoenn.listenPort];
  };
}
