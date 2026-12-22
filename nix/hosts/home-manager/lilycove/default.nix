{
  inputs,
  self,
  sharedPackageSets,
  ...
}: {
  flake.homeConfigurations."aly@lilycove" = inputs.home-manager.lib.homeManagerConfiguration {
    pkgs = sharedPackageSets.x86_64-linux;
    modules =
      (with self.homeModules; [
        antigravityCli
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
        tg
        tmux
        zedEditor
        zoxide
      ])
      ++ [
        {
          home = {
            username = "aly";
            homeDirectory = "/home/aly";
            stateVersion = "26.05";
            backupFileExtension = "backup";
          };

          fonts.fontconfig.enable = true;
          systemd.user.startServices = "sd-switch";

          targets.genericLinux = {
            enable = true;
            # Only CLI tools and native Zed config; no Nix-packaged GUI apps need GPU drivers.
            gpu.enable = false;
          };

          # Manage Zed settings, keymaps, and MCP config for a natively installed binary.
          programs.zed-editor.package = null;
        }
      ];
  };
}
