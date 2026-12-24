{
  inputs,
  self,
  ...
}: {
  perSystem = {
    pkgs,
    lib,
    system,
    ...
  }:
    lib.optionalAttrs (system == "x86_64-linux") {
      packages.hoenn-dashboard = pkgs.callPackage (inputs.hoenn-dashboard + "/package.nix") {};
    };
  flake.nixosModules.mauville = {pkgs, ...}: {
    systemd.services.hoenn-dashboard = {
      wantedBy = ["multi-user.target"];
      after = ["network-online.target"];
      wants = ["network-online.target"];
      environment.BIND_ADDRESS = inputs.wg-hoenn.lib.network.nodes.mauville.address;
      serviceConfig = {
        ExecStart = "${pkgs.bun}/bin/bun ${self.packages.x86_64-linux.hoenn-dashboard}/server.ts";
        Restart = "on-failure";
        RestartSec = 5;
        DynamicUser = true;
        ProtectSystem = "strict";
        ProtectHome = true;
        PrivateTmp = true;
        NoNewPrivileges = true;
      };
    };
  };
}
