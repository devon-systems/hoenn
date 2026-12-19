{
  inputs,
  self,
  ...
}: {
  flake.nixosModules.dewford = {
    networking.hostName = "dewford";
    # Keep Nix downloads and store retention tight on 8 GiB / 150 GiB VMs.
    hoenn.nix = {
      gcMaxAge = "3d";
      downloadBufferSize = 128 * 1024 * 1024;
      keepOutputs = false;
    };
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
      neovimLight
    ];
  };

  flake.nixosConfigurations.dewford = inputs.nixpkgs.lib.nixosSystem {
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
      incusGuest
      cBuildTools
      rsync
      vmMemory
      remoteBuilds
      linger
      docker
      dewford
    ];
  };

  blzrd.nodes.dewford = {
    output = self.nixosConfigurations.dewford.config.system.build.toplevel;
    type = "nixos";
    user = "root";
  };
}
