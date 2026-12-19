{
  inputs,
  self,
  ...
}: let
  module = key: integration: {
    inherit key;
    imports = [integration];

    home-manager = {
      backupFileExtension = "backup";
      extraSpecialArgs = {inherit self;};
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
    systemModules.homeManager = {
      imports = [inputs.home-manager.nixosModules.home-manager];

      # The activation login shell needs Ubuntu's profile tools and native Nix.
      systemd.services.home-manager-aly.path = [
        "/usr"
        "/nix/var/nix/profiles/default"
      ];

      home-manager = {
        useGlobalPkgs = true;
        useUserPackages = false;
        # Keep the ~/.nix-profile path used by Aly's login shell.
        enableLegacyProfileManagement = true;
        backupFileExtension = "before-home-manager";
        extraSpecialArgs = {inherit self;};
      };
    };

    homeModules.homeManager.programs.home-manager.enable = true;
  };
}
