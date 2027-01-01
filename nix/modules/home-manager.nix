{inputs, ...}: let
  module = key: integration: {
    inherit key;
    imports = [integration];

    home-manager = {
      backupFileExtension = "backup";
      useGlobalPkgs = true;
      useUserPackages = true;

      users.aly.home = {
        username = "aly";
        stateVersion = "26.05";
      };
    };
  };
in {
  flake = {
    nixosModules.homeManager = module "hoenn.nixosModules.homeManager" inputs.home-manager.nixosModules.home-manager;
    darwinModules.homeManager = module "hoenn.darwinModules.homeManager" inputs.home-manager.darwinModules.home-manager;
    homeModules.homeManager.programs.home-manager.enable = true;
  };
}
