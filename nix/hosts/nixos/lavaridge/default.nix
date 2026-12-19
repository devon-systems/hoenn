{
  inputs,
  self,
  ...
}: {
  flake.nixosConfigurations.lavaridge = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    modules = [self.nixosModules.lavaridge];
  };

  flake.nixosModules.lavaridge = {
    networking.hostName = "lavaridge";
    # Keep build/check toolchains warm longer on the 2 TB primary workstation.
    hoenn.nix.gcMaxAge = "30d";
    system.stateVersion = "26.05";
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

    imports = with self.nixosModules; [
      inputs.determinate.nixosModules.default
      nixpkgs
      authorizedKeys
      fish
      fonts
      t3codeCli
      aly
      comin
      nh
      nix
      sudo
      sshd
      sops
      homeManager
      locale
      nixLd
      journald
      timezone
      zswap
      tailscale
      helium
      openlogi
      zen
      docker
      gnome
      homebrew
      nfsClient
      remoteBuilds
      inputs.disko.nixosModules.disko
      autoUpgrade
      lanzaboote
      avahi
      fwupd
      networkmanager
      wifi
      btrfsScrub
      tuned
      swap
      backupMetrics
      alloy
      smartctl
      filesystemMetrics
      observabilityCanary
      syncthing
      wireguardHoenn
      graphicalBoot
      trackpoint
      qmk
      steamHardware
      appimage
      flatpak
      xdgPortal
      pipewire
      printing
      upower
      linger
    ];
  };

  blzrd.nodes.lavaridge = {
    output = self.nixosConfigurations.lavaridge.config.system.build.toplevel;
    type = "nixos";
    user = "root";
  };
}
