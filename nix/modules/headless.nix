_: {
  flake.nixosModules.headless = {
    systemd.enableEmergencyMode = false;
  };
}
