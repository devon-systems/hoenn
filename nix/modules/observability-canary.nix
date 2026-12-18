_: {
  flake.nixosModules.observabilityCanary = {pkgs, ...}: {
    systemd.services.observability-canary = {
      description = "Emit a log collection heartbeat";
      serviceConfig.Type = "oneshot";
      script = ''
        echo "observability_canary timestamp=$(${pkgs.coreutils}/bin/date +%s)"
      '';
    };
    systemd.timers.observability-canary = {
      wantedBy = ["timers.target"];
      timerConfig = {
        OnBootSec = "1m";
        OnUnitActiveSec = "1m";
      };
    };
  };
  flake.darwinModules.observabilityCanary = {pkgs, ...}: {
    launchd.daemons.observability-canary = {
      script = ''
        echo "observability_canary timestamp=$(${pkgs.coreutils}/bin/date +%s)"
      '';
      serviceConfig = {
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
