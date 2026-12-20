{
  lib,
  self,
  ...
}: let
  alloyConfig = import ./_config.nix;
in {
  flake = {
    nixosModules.alloy = {config, ...}: {
      key = "hoenn.nixosModules.alloy";
      imports = [self.nixosModules.wireguardHoenn];

      services.alloy = {
        enable = true;
        extraFlags = [
          "--disable-reporting"
          "--server.http.listen-addr=127.0.0.1:12345"
          "--storage.path=/var/lib/alloy"
        ];
      };
      environment.etc."alloy/config.alloy".text = alloyConfig {
        hostName = config.networking.hostName;
        isLinux = true;
        smartctlEnabled = config.services.prometheus.exporters.smartctl.enable or false;
        cominPort =
          if config.services.comin.enable or false
          then config.services.comin.exporter.port
          else null;
        server =
          if config.networking.hostName == "mauville"
          then "127.0.0.1"
          else "mauville.hoenn";
      };
    };

    darwinModules.alloy = {
      config,
      pkgs,
      ...
    }: let
      configuration = pkgs.writeText "config.alloy" (alloyConfig {
        hostName = config.networking.hostName;
        isLinux = false;
        server = "mauville.narwhal-snapper.ts.net";
        cominPort =
          if config.services.comin.enable or false
          then config.services.comin.exporter.port
          else null;
      });
    in {
      imports = [self.darwinModules.tailscale];

      launchd.daemons.alloy = let
        alloyRunner = pkgs.writeShellApplication {
          name = "alloy-darwin-run";
          text = ''
            /bin/mkdir -p /var/lib/alloy
            exec ${lib.getExe pkgs.grafana-alloy} run ${configuration} \
              --storage.path=/var/lib/alloy \
              --server.http.listen-addr=127.0.0.1:12345 \
              --disable-reporting
          '';
        };
      in {
        serviceConfig = {
          ProgramArguments = [(lib.getExe alloyRunner)];
          KeepAlive = true;
          RunAtLoad = true;
          ProcessType = "Background";
          ThrottleInterval = 10;
        };
      };
    };
  };
}
