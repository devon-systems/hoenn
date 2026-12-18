_: let
  variables = let
    FLAKE = "github:devon-systems/hoenn";
  in {
    inherit FLAKE;
    NH_FLAKE = FLAKE;
  };

  environmentFor = systemPackages: {
    inherit systemPackages;
    inherit variables;
  };
in {
  flake = {
    nixosModules.nh = {pkgs, ...}: {
      environment = environmentFor [pkgs.git];
      programs.nh.enable = true;
    };

    darwinModules.nh = {pkgs, ...}: {
      environment = environmentFor [
        pkgs.git
        pkgs.nh
      ];
    };

    homeModules.nh = {pkgs, ...}: {
      home = {
        packages = [pkgs.nh];
        sessionVariables = variables;
      };
    };
  };
}
