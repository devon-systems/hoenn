{self, ...}: {
  flake = {
    nixosModules.aly = {
      config,
      lib,
      pkgs,
      ...
    }: {
      imports = [
        self.nixosModules.fish
        self.nixosModules.sops
      ];

      nix.settings.trusted-users = lib.mkAfter ["aly"];
      sops.secrets.aly-password = {
        neededForUsers = true;
        sopsFile = self.lib.repoFile "secrets/aly-password.yaml";
      };

      users = {
        groups.aly = {};

        users.aly = {
          description = "Aly Raffauf";
          extraGroups = [
            "cdrom"
            "dialout"
            "docker"
            "libvirtd"
            "lp"
            "networkmanager"
            "plugdev"
            "scanner"
            "transmission"
            "video"
            "wheel"
          ];
          group = "aly";
          hashedPasswordFile = config.sops.secrets.aly-password.path;
          home = "/home/aly";
          isNormalUser = true;
          shell = pkgs.fish;
          uid = 1000;
        };
      };
    };

    systemModules.aly = {
      # Ubuntu creates the account. Preserve its password database and group IDs.
      services.userborn.enable = false;
      users.groups.aly = {};
      users.users.aly = {
        isNormalUser = true;
        uid = 1000;
        group = "aly";
        home = "/home/aly";
      };
    };

    darwinModules.aly = {
      system.primaryUser = "aly";
      users.users.aly = {
        description = "Aly Raffauf";
        home = "/Users/aly";
      };
    };
  };
}
