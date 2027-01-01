{
  inputs,
  self,
  sharedPackageSets,
  ...
}: {
  flake.homeConfigurations."aly@rustboro" = inputs.home-manager.lib.homeManagerConfiguration {
    pkgs = sharedPackageSets.x86_64-linux;
    modules =
      (with self.homeModules; [
        antigravityCli
        appherder
        astral
        bun
        cargo
        claudeCode
        codex
        direnv
        eza
        fd
        fish
        fonts
        fzf
        gh
        git
        go
        herdr
        homeManager
        htop
        kubernetes
        lazygit
        mcp
        neovimLight
        nh
        nixYourShell
        npm
        opencode
        petal
        rbw
        ripgrep
        shellTools
        skills
        sops
        starship
        syncthing
        tg
        tmux
        zoxide
      ])
      ++ [
        ({config, ...}: {
          home = {
            username = "aly";
            homeDirectory = "/home/aly";
            stateVersion = "26.05";
            backupFileExtension = "backup";
          };

          fonts.fontconfig.enable = true;
          targets.genericLinux.enable = true;
          systemd.user.startServices = "sd-switch";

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
        })
      ];
  };
}
