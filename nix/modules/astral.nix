_: {
  flake.homeModules.astral = {
    config,
    lib,
    pkgs,
    ...
  }: let
    uv = config.programs.uv;
    pruneEnabled = uv.enable && uv.package != null;
    pruneCommand = [(lib.getExe uv.package) "cache" "prune"];
  in {
    home.packages = with pkgs; [
      python3
    ];

    systemd.user = lib.mkIf (pruneEnabled && pkgs.stdenv.hostPlatform.isLinux) {
      services.uv-cache-prune = {
        Unit.Description = "Prune the uv cache";
        Service = {
          Type = "oneshot";
          ExecStart = lib.escapeShellArgs pruneCommand;
        };
      };
      timers.uv-cache-prune = {
        Timer = {
          OnCalendar = "Sat *-*-* 04:15:00";
          Persistent = true;
        };
        Install.WantedBy = ["timers.target"];
      };
    };

    launchd.agents.uv-cache-prune = lib.mkIf (pruneEnabled && pkgs.stdenv.hostPlatform.isDarwin) {
      enable = true;
      config = {
        ProgramArguments = pruneCommand;
        ProcessType = "Background";
        StartCalendarInterval = {
          Weekday = 6;
          Hour = 4;
          Minute = 15;
        };
      };
    };

    programs = {
      ruff.enable = true;
      ty.enable = true;

      uv = {
        enable = true;

        python.versions = [
          "3.14"
          "3.15"
        ];
      };
    };
  };
}
