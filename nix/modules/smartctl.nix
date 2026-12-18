_: {
  flake.nixosModules.smartctl = {
    services.prometheus.exporters.smartctl = {
      enable = true;
      listenAddress = "127.0.0.1";
      maxInterval = "5m";
      extraFlags = ["--smartctl.powermode-check=standby"];
    };
  };
}
