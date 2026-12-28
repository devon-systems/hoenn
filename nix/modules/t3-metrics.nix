{
  inputs,
  self,
  ...
}: let
  # Bind ingestion to the tailnet. Attribute reports by peer IP, not a client label.
  hosts = {
    "100.118.168.114" = "lavaridge";
    "100.111.14.74" = "dewford";
    "${address}" = "mauville";
    "100.99.254.69" = "fortree";
    "100.99.113.3" = "slateport";
    "100.89.24.97" = "fallarbor";
    "100.66.38.68" = "mossdeep";
    "100.96.32.116" = "oldale";
    "100.79.203.118" = "pacifidlog";
    "100.101.20.12" = "petalburg";
    "100.65.62.85" = "verdanturf";
    "100.120.155.104" = "lilycove";
  };
  address = self.lib.t3MetricsAddress;
  endpoint = "http://${address}:4318";
in {
  flake = {
    nixosModules.mauville = {
      systemd.services.hoenn-dashboard = {
        after = ["tailscaled.service"];
        environment = {
          AGENT_HOSTS = builtins.toJSON hosts;
          AGENT_BIND = address;
        };
        serviceConfig.StateDirectory = "hoenn-dashboard";
      };
    };
    homeModules.t3Metrics = {
      pkgs,
      lib,
      ...
    }: let
      command = ["${pkgs.python3}/bin/python3" "${inputs.hoenn-dashboard}/collect.py" "${endpoint}/accounting"];
    in {
      key = "hoenn.homeModules.t3Metrics";
      systemd.user = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
        services.hoenn-agents = {
          Unit.Description = "Report T3 run and token counts to Hoenn";
          Service = {
            Type = "oneshot";
            ExecStart = lib.escapeShellArgs command;
          };
        };
        timers.hoenn-agents = {
          Timer = {
            OnStartupSec = "30s";
            OnUnitInactiveSec = "60s";
            AccuracySec = "5s";
          };
          Install.WantedBy = ["timers.target"];
        };
      };
      launchd.agents = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
        hoenn-agents = {
          enable = true;
          config = {
            ProgramArguments = command;
            RunAtLoad = true;
            StartInterval = 60;
            ProcessType = "Background";
          };
        };
        hoenn-t3-metrics = {
          enable = true;
          config = {
            ProgramArguments = ["/bin/launchctl" "setenv" "T3CODE_OTLP_METRICS_URL" self.lib.t3MetricsUrl];
            RunAtLoad = true;
          };
        };
      };
    };
  };
}
