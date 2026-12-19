{
  inputs,
  self,
  ...
}: {
  flake.systemConfigs.rustboro = inputs.system-manager.lib.makeSystemConfig {
    allowUnsupportedNixpkgs = true;
    modules = [
      self.systemModules.aly
      self.systemModules.homeManager
      self.systemModules.nixpkgs
      self.systemModules.nix
      self.systemModules.systemManagerCompatibility
      self.systemModules.systemManager
      self.systemModules.zram
      {
        home-manager.users.aly.imports = with self.homeModules; [
          appherder
          antigravityCli
          astral
          bun
          cargo
          claudeCode
          codex
          homeManager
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
          htop
          sops
          kubernetes
          lazygit
          mcp
          neovim
          nixYourShell
          npm
          opencode
          petal
          rbw
          ripgrep
          shellTools
          skills
          starship
          t3codeCli
          tg
          tmux
          zoxide
          nh
          rustboro
        ];
      }
    ];
  };

  blzrd.nodes.rustboro = {
    output = self.systemConfigs.rustboro;
    type = "system-manager";
    user = "root";
  };
}
