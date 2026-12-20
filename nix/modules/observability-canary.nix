_: let
  mkCanary = pkgs:
    pkgs.writeShellApplication {
      name = "observability-canary";
      runtimeInputs = [pkgs.coreutils];
      text = ''
        echo "observability_canary timestamp=$(date +%s)"
      '';
    };
in {
  flake.nixosModules.observabilityCanary = {
    lib,
    pkgs,
    ...
  }: {
    systemd.services.observability-canary = {
      description = "Emit a log collection heartbeat";
      serviceConfig = {
        Type = "oneshot";
        ExecStart = lib.getExe (mkCanary pkgs);
      };
    };
    systemd.timers.observability-canary = {
      wantedBy = ["timers.target"];
      timerConfig = {
        OnBootSec = "1m";
        OnUnitActiveSec = "1m";
      };
    };
  };
  flake.darwinModules.observabilityCanary = {
    lib,
    pkgs,
    ...
  }: {
    launchd.daemons.observability-canary = {
      serviceConfig = {
        ProgramArguments = [(lib.getExe (mkCanary pkgs))];
        RunAtLoad = true;
        StartInterval = 60;
        StandardOutPath = "/var/log/observability-canary.log";
        StandardErrorPath = "/var/log/observability-canary.log";
      };
    };
    system.newsyslog.enable = true;
    system.newsyslog.files.observability = [
      {
        logfilename = "/var/log/observability-canary.log";
        count = 7;
        size = "1024";
        flags = ["N" "Z"];
      }
    ];
  };
}
