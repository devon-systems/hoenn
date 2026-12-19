{
  inputs,
  self,
  ...
}: {
  flake.darwinModules.fallarbor = {
    networking = let
      hostName = "fallarbor";
    in {
      inherit hostName;
      computerName = hostName;
      localHostName = hostName;
    };
    # Keep GC aggressive on Fallarbor's 233 GiB SSD.
    hoenn.nix.gcMaxAge = "3d";
    system.stateVersion = 6;
    home-manager.users.aly.imports = with self.homeModules; [
      albedo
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
      appherder
      chatgpt
      ghostty
      grokBot
      orca
      signalDesktop
      slack
      switchyard
      t3code
      vesktop
      vicinae
      vscode
      zedEditor
      himalaya
    ];
  };

  flake.darwinConfigurations.fallarbor = inputs.nix-darwin.lib.darwinSystem {
    modules = with self.darwinModules; [
      nixpkgs
      authorizedKeys
      nh
      nix
      remoteBuilds
      sudo
      sshd
      sops
      chatgpt
      ghostty
      helium
      openlogi
      signalDesktop
      slack
      t3code
      vesktop
      vscode
      zedEditor
      zen
      macosDefaults
      homebrew
      mas
      firewall
      bitwarden
      mCli
      navibeat
      podman
      fish
      fonts
      aly
      homeManager
      syncthing
      tailscale
      wireguardHoenn
      fallarbor
    ];
  };

  blzrd.nodes.fallarbor = {
    output = self.darwinConfigurations.fallarbor.config.system.build.toplevel;
    type = "darwin";
    user = "aly";
  };
}
