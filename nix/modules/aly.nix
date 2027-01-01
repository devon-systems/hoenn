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
          extraGroups = ["wheel"] ++ lib.optional config.networking.networkmanager.enable "networkmanager";
          group = "aly";
          hashedPasswordFile = config.sops.secrets.aly-password.path;
          home = "/home/aly";
          isNormalUser = true;
          shell = pkgs.fish;
          uid = 1000;
        };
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
