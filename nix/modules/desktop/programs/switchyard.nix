{inputs, ...}: {
  flake.homeModules.desktop = {
    imports = [inputs.switchyard.homeManagerModules.switchyard];

    config = {
      programs.switchyard.enable = true;
    };
  };
}
