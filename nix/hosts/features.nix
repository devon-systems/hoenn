{
  inputs,
  self,
  ...
}: {
  # Import order affects merged lists such as systemPackages and kernelParams.
  _module.args.features = {
    nixos = with self.nixosModules; [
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
    ];

    devVm = with self.nixosModules; [
      headless
      incusGuest
      devTools
      vmMemory
      linger
      docker
    ];

    physicalNixos = with self.nixosModules; [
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
    ];

    desktopNixos = with self.nixosModules; [
      graphicalBoot
      trackpoint
      qmk
      steamHardware
      appimage
      flatpak
      pipewire
      printing
      upower
    ];

    darwin = with self.darwinModules; [
      nixpkgs
      authorizedKeys
      nh
      nix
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
    ];

    home = with self.homeModules; [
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
    ];

    desktopHome = with self.homeModules; [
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
