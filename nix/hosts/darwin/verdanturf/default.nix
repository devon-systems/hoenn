{
  inputs,
  self,
  ...
}: {
  flake.darwinModules.verdanturf = {
    networking = let
      hostName = "verdanturf";
    in {
      inherit hostName;
      computerName = hostName;
      localHostName = hostName;
    };
    system.stateVersion = 6;
    home-manager.users.aly.imports = with self.homeModules; [
      t3Metrics
      antigravityCli
      astral
      bun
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
      herdr
      htop
      sops
      lazygit
      mcp
      neovimLight
      nixYourShell
      npm
      rbw
      ripgrep
      shellTools
      skills
      starship
      tg
      zoxide
      nh
      chatgpt
      ghostty
      grokBot
      orca
      slack
      switchyard
      vesktop
      zedEditor
    ];
  };

  flake.darwinConfigurations.verdanturf = inputs.nix-darwin.lib.darwinSystem {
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
      openlogi
      slack
      t3code
      vesktop
      zedEditor
      zen
      macosDefaults
      homebrew
      mas
      firewall
      bitwarden
      mCli
      navibeat
      fish
      fonts
      aly
      homeManager
      syncthing
      tailscale
      wireguardHoenn
      verdanturf
    ];
  };
}
