{self, ...}: {
  flake.nixosModules.k3s = {config, ...}: {
    imports = [
      self.nixosModules.sops
      self.nixosModules.wireguardHoenn
    ];

    sops.secrets.k3s-token = {
      sopsFile = self.lib.repoFile "secrets/k3s.yaml";
      key = "TOKEN";
      mode = "0400";
    };

    services.k3s = {
      enable = true;
      tokenFile = config.sops.secrets.k3s-token.path;
      extraFlags = ["--flannel-iface=hoenn"];

      # Leave ordinary pods their usual 30-second termination budget.
      gracefulNodeShutdown = {
        enable = true;
        shutdownGracePeriod = "45s";
      };
    };

    systemd.services.k3s = {
      after = ["wireguard-hoenn.target"];
      wants = ["wireguard-hoenn.target"];
    };

    systemd.services.k3s-image-prune = {
      description = "Prune unused k3s containerd images";
      after = ["k3s.service"];
      requires = ["k3s.service"];
      environment.CONTAINER_RUNTIME_ENDPOINT = "unix:///run/k3s/containerd/containerd.sock";
      serviceConfig = {
        Type = "oneshot";
        Nice = 10;
        IOSchedulingClass = "idle";
        ExecStart = "${config.services.k3s.package}/bin/k3s crictl -c /dev/null --timeout 5m rmi --prune";
      };
    };

    systemd.timers.k3s-image-prune = {
      description = "Weekly k3s containerd image prune";
      wantedBy = ["timers.target"];
      timerConfig = {
        OnCalendar = "weekly";
        Persistent = true;
        RandomizedDelaySec = "2h";
      };
    };
  };
}
