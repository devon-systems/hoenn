{
  inputs,
  self,
  ...
}: let
  address = self.lib.t3MetricsAddress;
  endpoint = "http://${address}:4318";
in {
  flake = {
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
