{
  inputs,
  self,
  ...
}: {
  flake.nixosModules.mauville = {
    networking.hostName = "mauville";
    system.stateVersion = "26.05";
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
      himalaya
    ];
  };

  flake.nixosConfigurations.mauville = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    modules = with self.nixosModules; [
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
      headless
      k3s
      nfsClient
      remoteBuilds
      inputs.disko.nixosModules.disko
      autoUpgrade
      lanzaboote
      avahi
      fwupd
      networkmanager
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
      wireguardHoennLan
      linger
      mauville
    ];
  };

  blzrd.nodes.mauville = {
    output = self.nixosConfigurations.mauville.config.system.build.toplevel;
    type = "nixos";
    user = "root";
  };
}
