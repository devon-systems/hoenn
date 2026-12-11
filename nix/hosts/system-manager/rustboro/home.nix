_: {
  flake.homeModules.rustboro = {
    config,
    self,
    ...
  }: {
    imports = [self.homeModules.syncthing];

    home.packages = [config.programs.home-manager.package];
    home.stateVersion = "26.05";

    targets.genericLinux.enable = true;
    systemd.user.startServices = "sd-switch";

    programs.appherder.enable = true;

    services.appherder = {
      enable = true;
      upgrade.enable = true;
    };

    sops.secrets = {
      syncthing-cert = {
        sopsFile = self.lib.repoFile "secrets/syncthing-rustboro.yaml";
        key = "cert";
      };

      syncthing-key = {
        sopsFile = self.lib.repoFile "secrets/syncthing-rustboro.yaml";
        key = "key";
      };
    };

    hoenn.syncthing = {
      enable = true;
      cert = config.sops.secrets.syncthing-cert.path;
      key = config.sops.secrets.syncthing-key.path;
      folders.sync.enable = true;
    };

    systemd.user.services.syncthing.Unit = {
      Requires = ["sops-nix.service"];
      After = ["sops-nix.service"];
    };
  };
}
