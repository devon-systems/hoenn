_: {
  flake.nixosModules.headless = {lib, ...}: {
    documentation.man.cache = {
      # NixOS enables the man-db cache by default; skip it on headless hosts to save RAM and rebuild time.
      enable = lib.mkForce false;
      generateAtRuntime = false;
    };

    systemd.enableEmergencyMode = false;
  };
}
