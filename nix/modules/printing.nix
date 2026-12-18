_: {
  flake.nixosModules.printing = {
    programs.system-config-printer.enable = true;
    services.printing.enable = true;
  };
}
