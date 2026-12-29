{
  inputs,
  self,
  ...
}: {
  flake.darwinModules.mossdeep = {
    networking = let
      hostName = "mossdeep";
    in {
      inherit hostName;
      computerName = hostName;
      localHostName = hostName;
      knownNetworkServices = ["Ethernet"];
    };
    hoenn.nix.gcMaxAge = "3d";
    system.stateVersion = 6;
    homebrew.brews = ["node_exporter"];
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

  flake.darwinConfigurations.mossdeep = inputs.nix-darwin.lib.darwinSystem {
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
      mossdeep
    ];
  };

  blzrd.nodes.mossdeep = {
    output = self.darwinConfigurations.mossdeep.config.system.build.toplevel;
    type = "darwin";
    user = "aly";
  };
}
