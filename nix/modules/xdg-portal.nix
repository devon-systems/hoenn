_: {
  flake.nixosModules.xdgPortal = {pkgs, ...}: {
    key = "hoenn.nixosModules.xdgPortal";

    xdg.portal = {
      enable = true;
      config.common.default = "*";
      extraPortals = [pkgs.xdg-desktop-portal-gtk];
      xdgOpenUsePortal = true;
    };
  };
}
