{
  inputs,
  self,
  ...
}: {
  flake.darwinModules.fortree = {
    networking = let
      hostName = "fortree";
    in {
      inherit hostName;
      computerName = hostName;
      localHostName = hostName;
    };
    system.stateVersion = 6;
    home-manager.users.aly.imports = with self.homeModules; [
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

  flake.darwinConfigurations.fortree = inputs.nix-darwin.lib.darwinSystem {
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
      fortree
    ];
  };
}
