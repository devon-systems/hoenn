_: {
  flake.nixosModules.tuned = {
    services.tuned = {
      enable = true;
      settings.dynamic_tuning = true;
    };
  };
}
