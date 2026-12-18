_: let
  fonts = pkgs:
    with pkgs; [
      adwaita-fonts
      nerd-fonts.caskaydia-cove
      nerd-fonts.fira-code
    ];
in {
  flake = {
    nixosModules.fonts = {pkgs, ...}: {
      fonts.packages = fonts pkgs;
    };

    homeModules.fonts = {pkgs, ...}: {
      home.packages = fonts pkgs;
    };

    darwinModules.fonts = {pkgs, ...}: {
      fonts.packages = fonts pkgs;
    };
  };
}
