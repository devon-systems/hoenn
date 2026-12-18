_: {
  flake.homeModules.ripgrep = {
    programs.ripgrep = {
      enable = true;
      arguments = ["--pretty"];
    };

    programs.ripgrep-all.enable = true;
  };
}
