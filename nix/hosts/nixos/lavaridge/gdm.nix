_: {
  flake.nixosModules.lavaridge = {
    services.displayManager.gdm.autoSuspend = false;
  };
}
