_: {
  flake.homeModules.nixYourShell = {
    programs.nix-your-shell = {
      enable = true;
      nix-output-monitor.enable = true;
    };
  };
}
