{inputs, ...}: {
  flake.homeModules.switchyard = {
    imports = [inputs.switchyard.homeManagerModules.switchyard];

    config = {
      programs.switchyard = {
        enable = true;
        browserIntegration.enable = true;
      };
    };
  };
}
