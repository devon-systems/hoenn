_: {
  flake.nixosModules.docker = {
    config,
    lib,
    pkgs,
    ...
  }: {
    users.users.aly.extraGroups = lib.mkIf (config.users.users ? aly) ["docker"];

    virtualisation.docker = {
      enable = true;
      enableOnBoot = false;

      autoPrune = {
        enable = true;
        randomizedDelaySec = "1h";
        # Keep volumes, which may contain persistent application data.
        flags = ["--all" "--filter" "until=168h"];
      };
    };

    environment.systemPackages = [pkgs.docker-compose];

    # Stop dockerd/containerd once idle after socket activation or scheduled pruning.
    # Bound to docker.service so the timer does not run while Docker is dormant.
    systemd.services.docker-idle-stop = let
      dockerIdleStop = pkgs.writeShellApplication {
        name = "docker-idle-stop";
        runtimeInputs = [
          config.virtualisation.docker.package
          pkgs.gnugrep
          pkgs.iproute2
          pkgs.systemd
        ];
        text = ''
          if ! systemctl is-active --quiet docker.service; then
            exit 0
          fi

          if systemctl is-active --quiet docker-prune.service; then
            exit 0
          fi

          if ss -Hx state connected | grep -Eq '(^|[[:space:]])(/var)?/run/docker\.sock([[:space:]]|$)'; then
            exit 0
          fi

          if [ -n "$(docker ps -q)" ]; then
            exit 0
          fi

          if [ -n "$(docker events --since 15m --until 0s)" ]; then
            exit 0
          fi

          systemctl stop docker.service
        '';
      };
    in {
      description = "Stop Docker daemon when idle";
      serviceConfig = {
        Type = "oneshot";
        ExecStart = lib.getExe dockerIdleStop;
      };
    };

    systemd.timers.docker-idle-stop = {
      description = "Periodically stop idle Docker daemon";
      wantedBy = ["docker.service"];
      bindsTo = ["docker.service"];
      after = ["docker.service"];
      timerConfig = {
        OnActiveSec = "15min";
        OnUnitActiveSec = "5min";
      };
    };
  };
}
