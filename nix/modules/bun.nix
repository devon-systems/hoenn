_: {
  flake.homeModules.bun = {
    config,
    lib,
    pkgs,
    ...
  }: let
    bun = config.programs.bun;
    pruneEnabled = bun.enable && bun.package != null;
    pruneCommand = [(lib.getExe bun.package) "pm" "cache" "prune"];
  in {
    key = "hoenn.homeModules.bun";

    options.programs.bun.packages = lib.mkOption {
      type = lib.types.listOf lib.types.nonEmptyStr;
      default = [];
      example = ["prettier@latest"];
      description = "Package specs to install globally with bun add --trust on each Home Manager activation.";
    };

    config = {
      programs.bun.enable = true;
      home.sessionPath = ["${config.home.homeDirectory}/.bun/bin"];

      systemd.user = lib.mkIf (pruneEnabled && pkgs.stdenv.hostPlatform.isLinux) {
        services.bun-cache-prune = {
          Unit.Description = "Prune the Bun package cache";
          Service = {
            Type = "oneshot";
            ExecStart = lib.escapeShellArgs pruneCommand;
          };
        };
        timers.bun-cache-prune = {
          Timer = {
            OnCalendar = "Sat *-*-* 04:00:00";
            Persistent = true;
          };
          Install.WantedBy = ["timers.target"];
        };
      };

      launchd.agents.bun-cache-prune = lib.mkIf (pruneEnabled && pkgs.stdenv.hostPlatform.isDarwin) {
        enable = true;
        config = {
          ProgramArguments = pruneCommand;
          ProcessType = "Background";
          StartCalendarInterval = {
            Weekday = 6;
            Hour = 4;
            Minute = 0;
          };
        };
      };

      home.activation.bunPackages = lib.mkIf (bun.enable && bun.packages != []) (lib.hm.dag.entryAfter ["linkGeneration"] ''
        (
          export PATH=${lib.makeBinPath [pkgs.nodejs]}:"$PATH"
          run ${lib.getExe bun.package} add --global --trust -- ${lib.escapeShellArgs (lib.unique bun.packages)}
        )
      '');
    };
  };
}
