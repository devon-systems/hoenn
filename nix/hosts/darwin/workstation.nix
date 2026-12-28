{self, ...}: {
  flake.darwinModules.workstation = {config, ...}: {
    imports = with self.darwinModules; [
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
      tailscale
      llamaCpp
    ];

    networking = {
      computerName = config.networking.hostName;
      localHostName = config.networking.hostName;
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
      lazygit
      mcp
      neovim
      nixYourShell
      npm
      petal
      rbw
      ripgrep
      shellTools
      skills
      starship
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
    ];
  };
}
