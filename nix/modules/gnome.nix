_: {
  flake.nixosModules.gnome = {pkgs, ...}: {
    environment.systemPackages = with pkgs; [
      gnomeExtensions.appindicator
      gnomeExtensions.dash-to-dock
    ];

    services = {
      desktopManager.gnome.enable = true;
      displayManager.gdm.enable = true;
    };
  };
}
