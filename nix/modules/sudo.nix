_: let
  module = {
    security.sudo = {
      enable = true;
      wheelNeedsPassword = false;
    };
  };
in {
  flake = {
    nixosModules.sudo = module;
    systemModules.sudo = module;

    darwinModules.sudo = {
      security = {
        pam.services.sudo_local = {
          reattach = true;
          touchIdAuth = true;
          watchIdAuth = true;
        };

        sudo.extraConfig = ''
          root ALL=(ALL) NOPASSWD: ALL
          %admin ALL=(ALL) NOPASSWD: ALL
        '';
      };
    };
  };
}
