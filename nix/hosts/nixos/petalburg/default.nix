{
  inputs,
  self,
  ...
}: {
  flake.nixosModules.petalburg = {
    networking.hostName = "petalburg";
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

  flake.nixosConfigurations.petalburg = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    specialArgs = {inherit self;};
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
      dewfordVm
      oldaleVm
      docker
      nfsClient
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
      linger
      petalburg
    ];
  };

  blzrd.nodes.petalburg = {
    output = self.nixosConfigurations.petalburg.config.system.build.toplevel;
    type = "nixos";
    user = "root";
  };
}
