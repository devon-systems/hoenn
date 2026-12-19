_: {
  flake.nixosModules.printing = {
    config,
    lib,
    ...
  }: {
    programs.system-config-printer.enable = true;
    services.printing.enable = true;
    users.users.aly.extraGroups = lib.mkIf (config.users.users ? aly) ["lp"];
  };
}
